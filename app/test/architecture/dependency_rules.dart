/// Regras de dependência da seção 5 de docs/ARQUITETURA.md, verificadas pelos
/// `import`, `export` e `part` de cada arquivo.
library;

const _package = 'package:app/';
const _layers = {'domain', 'data', 'presentation'};

/// Implementações que moram em `core/`, com a mesma restrição das de `data/`.
const _coreImplementations = {
  'core/files/temporary_files.dart',
  'core/photos/system_photo_picker.dart',
  // A ponte gerada: nenhuma tela chama o Swift direto.
  'core/photos/photos.g.dart',
  'core/sharing/system_file_sharer.dart',
  'core/sharing/temporary_exported_files.dart',
};
const _topFolders = {'app', 'core', 'shared', 'features', 'l10n'};

/// Bibliotecas do SDK que não trazem Flutter, disco nem rede.
const _pureDart = {
  'dart:async',
  'dart:collection',
  'dart:convert',
  'dart:core',
  'dart:math',
  'dart:typed_data',
};

/// [sources] mapeia o caminho dentro de `lib/` para o código do arquivo.
List<String> findViolations(Map<String, String> sources) {
  final violations = <String>[];
  for (final MapEntry(key: path, value: source) in sources.entries) {
    final from = _Location(path);
    if (path.contains('/') && !_topFolders.contains(from.area)) {
      violations.add('$path: pasta não prevista no topo de lib/');
    }
    if (from.area == 'features' &&
        !_layers.contains(from.layer) &&
        !from.isModuleEntry) {
      violations.add('$path: fora de domain/, data/ e presentation/');
    }
    for (final uri in _directives(source)) {
      final reason = _check(sources, path, from, uri);
      if (reason != null) violations.add('$path -> $uri: $reason');
    }
  }
  return violations;
}

String? _check(
  Map<String, String> sources,
  String path,
  _Location from,
  String uri,
) {
  final target = _resolve(path, uri);
  if (from.layer == 'domain' && !_isAllowedInDomain(sources, from, uri, path)) {
    return 'domain/ é Dart puro';
  }
  if (from.layer == 'presentation' && _reachesDatabase(sources, path, uri)) {
    return 'a tela não acessa o banco';
  }
  if (target == null) return null;
  final to = _Location(target);
  switch (from.area) {
    case 'core' || 'shared':
      if (to.area == 'features' || to.area == 'app') {
        return '${from.area}/ não conhece módulos nem app/';
      }
    case 'features':
      if (to.area == 'app') return 'um módulo não conhece app/';
      if (to.area == 'features' && to.module != from.module) {
        return 'um módulo não importa outro';
      }
      // O `ToolModule` recebe as implementações prontas de `app/`.
      if (from.isModuleEntry && to.layer == 'data') {
        return 'o módulo não importa data/';
      }
      if (from.layer == 'presentation' && to.layer == 'data') {
        return 'presentation/ não importa data/';
      }
      if (from.layer == 'data' && to.layer == 'presentation') {
        return 'data/ não importa presentation/';
      }
    case 'l10n':
    case 'app':
      break;
  }
  if ((to.layer == 'data' || _coreImplementations.contains(target)) &&
      from.area != 'app' &&
      // Em `core/`, uma implementação pode se apoiar em outra.
      !(_coreImplementations.contains(path) &&
          _coreImplementations.contains(target)) &&
      !(from.area == 'features' && from.layer == 'data')) {
    return 'só app/ conhece as implementações';
  }
  return null;
}

/// Se importar [uri] entrega o banco, direto ou por reexportações de `core/` e
/// `shared/`.
bool _reachesDatabase(
  Map<String, String> sources,
  String path,
  String uri, [
  Set<String>? visited,
]) {
  if (uri.startsWith('package:sqflite')) return true;
  final target = _resolve(path, uri);
  if (target == null) return false;
  if (target.startsWith('core/database/')) return true;
  final area = _Location(target).area;
  if (area != 'core' && area != 'shared') return false;
  final seen = visited ?? <String>{};
  if (!seen.add(target)) return false;
  return _directives(
    sources[target] ?? '',
    keywords: 'export',
  ).any((next) => _reachesDatabase(sources, target, next, seen));
}

/// Um arquivo de `domain/` só usa Dart puro, o próprio `domain/` e arquivos de
/// `core/` que também sejam puros.
bool _isAllowedInDomain(
  Map<String, String> sources,
  _Location from,
  String uri,
  String path, [
  Set<String>? visited,
]) {
  if (uri.startsWith('dart:')) return _pureDart.contains(uri);
  final target = _resolve(path, uri);
  if (target == null) return false;
  final to = _Location(target);
  if (to.layer == 'domain' && to.module == from.module) return true;
  if (to.area != 'core') return false;
  final seen = visited ?? <String>{};
  if (!seen.add(target)) return true;
  final source = sources[target];
  return source != null &&
      _directives(
        source,
      ).every((next) => _isAllowedInDomain(sources, from, next, target, seen));
}

/// Caminho dentro de `lib/`, ou `null` se for de fora do app.
String? _resolve(String path, String uri) {
  if (uri.startsWith(_package)) return uri.substring(_package.length);
  if (uri.contains(':')) return null;
  return Uri.parse('lib:/$path').resolve(uri).path.substring(1);
}

Iterable<String> _directives(
  String source, {
  String keywords = 'import|export|part',
}) sync* {
  // Remove comentários sem confundir `//` dentro de textos.
  final code = source.replaceAllMapped(
    RegExp(
      r'''('(?:\\.|[^'\\\n])*'|"(?:\\.|[^"\\\n])*")|//[^\n]*|/\*[\s\S]*?\*/''',
    ),
    (match) => match[1] ?? ' ',
  );
  final directive = RegExp(
    '(?<=^|;)\\s*(?:$keywords)\\s+(?=[\'"])([^;]+);',
    multiLine: true,
  );
  final quoted = RegExp(r'''['"]([^'"]+)['"]''');
  for (final match in directive.allMatches(code)) {
    // Importações condicionais têm mais de um endereço. O nome testado na
    // condição (`dart.library.io`) não tem aspas e não entra.
    for (final uri in quoted.allMatches(match[1]!)) {
      // Ignora o valor comparado em `if (x == 'y')`.
      if (uri[1]!.endsWith('.dart') || uri[1]!.startsWith('dart:')) {
        yield uri[1]!;
      }
    }
  }
}

class _Location {
  _Location(String path) : _parts = path.split('/');

  final List<String> _parts;

  /// `app`, `core`, `shared`, `features`, `l10n` ou o nome de um arquivo solto.
  String get area => _parts.first;

  String? get module =>
      area == 'features' && _parts.length > 2 ? _parts[1] : null;

  /// `features/<módulo>/<módulo>_module.dart`, onde o contrato do módulo liga
  /// domain/ e presentation/.
  bool get isModuleEntry =>
      area == 'features' &&
      _parts.length == 3 &&
      _parts.last.endsWith('_module.dart');

  String? get layer =>
      area == 'features' && _parts.length > 3 ? _parts[2] : null;
}
