import 'dart:async';
import 'dart:io';

import 'exported_files.dart';
import 'named_copies.dart';

/// [ExportedFiles] de uma pasta temporária usada só para isso. Apaga apenas o
/// que [_owns] reconhece, e as cópias com nome sugerido desses arquivos.
///
/// Quem cria os arquivos pode estender a classe, e então espera por
/// [waitForCleanup] antes de gravar.
class TemporaryExportedFiles implements ExportedFiles {
  /// [directory] devolve a pasta, que pode ainda não existir. [owns] recebe o
  /// nome do arquivo, sem o caminho.
  TemporaryExportedFiles({
    required this.directory,
    required this._owns,
    this.sharedFileGrace = const Duration(minutes: 10),
    this._now = DateTime.now,
  });

  final Future<Directory> Function() directory;

  /// Quanto um arquivo entregue a outro app ainda fica no aparelho.
  final Duration sharedFileGrace;

  final bool Function(String name) _owns;
  final DateTime Function() _now;

  /// Os arquivos entregues e até quando ficam.
  final _expiring = <String, DateTime>{};

  /// A limpeza em andamento, para ela não apagar um arquivo recém-criado.
  Future<void>? _cleaning;

  Future<void> waitForCleanup() async => _cleaning;

  /// Apaga os arquivos da pasta, inclusive os que ficaram pela metade se o app
  /// foi encerrado no meio. Não chame enquanto um arquivo é criado.
  ///
  /// Uma falha em um arquivo não impede de apagar os demais; o retorno é
  /// `false` se algum ficou.
  Future<bool> deleteAll() {
    final cleaning = _deleteAll();
    _cleaning = cleaning;
    return cleaning;
  }

  Future<bool> _deleteAll() async {
    var left = false;
    try {
      final folder = await directory();
      if (!await folder.exists()) return true;
      await for (final entry in folder.list(followLinks: false)) {
        if (!_isOwn(entry)) continue;
        try {
          await entry.delete(recursive: entry is Directory);
        } on PathNotFoundException {
          // Já não existe, que é o que se queria.
        } on FileSystemException {
          left = true;
        }
      }
    } on Exception {
      return false;
    }
    return !left;
  }

  bool _isOwn(FileSystemEntity entry) {
    final name = entry.path.split('/').last;
    if (entry is File) return _owns(name);
    return entry is Directory &&
        name.endsWith(namedCopiesSuffix) &&
        _owns(name.substring(0, name.length - namedCopiesSuffix.length));
  }

  @override
  Future<void> discard(String path) async {
    if (_expiring.containsKey(path)) return;
    await _delete(path);
  }

  @override
  void discardLater(String path) {
    final until = _now().add(sharedFileGrace);
    _expiring[path] = until;
    Timer(sharedFileGrace, () {
      // Entregue de novo nesse meio tempo, vale o prazo mais novo.
      if (_expiring[path] == until) unawaited(_discardExpiring(path));
    });
  }

  /// Apaga o que já venceu. Para quando o app volta à frente: com ele
  /// suspenso, o prazo de [discardLater] não corre.
  Future<void> deleteExpiredFiles() async {
    final now = _now();
    for (final path in [
      for (final MapEntry(:key, :value) in _expiring.entries)
        if (!value.isAfter(now)) key,
    ]) {
      await _discardExpiring(path);
    }
  }

  Future<void> _discardExpiring(String path) {
    _expiring.remove(path);
    return _delete(path);
  }

  Future<void> _delete(String path) async {
    if (!_owns(path.split('/').last)) return;
    try {
      await File(path).delete();
    } on FileSystemException {
      // Já apagado, ou fica para a limpeza da próxima abertura.
    }
    try {
      await Directory(namedCopiesPath(path)).delete(recursive: true);
    } on FileSystemException {
      // Não houve cópia com outro nome, ou fica para a próxima abertura.
    }
  }
}
