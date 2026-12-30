import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'dependency_rules.dart';

/// Arquivos de um app fictício que cumpre as regras.
const valid = {
  'main.dart': "import 'app/registry.dart';",
  'app/registry.dart': '''
import 'package:app/features/a/data/repo.dart';
import '../features/a/presentation/screen.dart';
import '../core/sharing/system_file_sharer.dart';
''',
  'core/result.dart': "import 'failure.dart';",
  'core/failure.dart': '',
  'core/database/db.dart': "import 'package:sqflite/sqflite.dart';",
  'core/sharing/system_file_sharer.dart': '',
  'core/sharing/temporary_exported_files.dart': '',
  'l10n/strings.dart': '',
  'features/a/domain/entity.dart': '''
import 'dart:convert';
import '../../../core/result.dart';
''',
  'features/a/data/repo.dart': '''
import 'package:sqflite/sqflite.dart';
import '../../../core/database/db.dart';
import '../domain/entity.dart';
import '../../../core/sharing/temporary_exported_files.dart';
''',
  'features/a/presentation/screen.dart': '''
import 'package:material_ui/material_ui.dart';
import 'package:app/l10n/strings.dart';
import '../domain/entity.dart';
// import '../data/repo.dart';
/* import '../data/repo.dart'; */
''',
  'features/b/domain/entity.dart': '',
  // Reexportar algo que não é o banco, ou só importá-lo, não é problema.
  'core/barrel.dart': "export 'result.dart';",
  'core/uses_db.dart': "import 'database/db.dart';",
  'features/a/presentation/other.dart': '''
import '../../../core/barrel.dart';
import '../../../core/uses_db.dart';
''',
};

void main() {
  test('o código do app cumpre as regras', () {
    final sources = {
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          file.path.replaceAll(r'\', '/').substring('lib/'.length): file
              .readAsStringSync(),
    };

    expect(sources, contains('main.dart'));
    expect(sources, contains('core/result.dart'));
    expect(findViolations(sources), isEmpty);
  });

  test('não acusa um código que cumpre as regras', () {
    expect(findViolations(valid), isEmpty);
  });

  const screen = 'features/a/presentation/screen.dart';
  const entity = 'features/a/domain/entity.dart';
  const repo = 'features/a/data/repo.dart';
  final broken = <String, (String, String)>{
    'presentation importa data': (screen, "import '../data/repo.dart';"),
    'presentation importa data por package': (
      screen,
      "import 'package:app/features/a/data/repo.dart';",
    ),
    'presentation exporta data': (screen, "export '../data/repo.dart';"),
    'importação condicional de data': (
      screen,
      "import '../domain/entity.dart'\n"
          "    if (dart.library.io) '../data/repo.dart';",
    ),
    'segunda importação na mesma linha': (
      screen,
      "import '../domain/entity.dart'; import '../data/repo.dart';",
    ),
    'presentation usa sqflite': (
      screen,
      "import 'package:sqflite/sqflite.dart';",
    ),
    'presentation usa o banco de core': (
      screen,
      "import '../../../core/database/db.dart';",
    ),
    'domain importa Flutter': (
      entity,
      "import 'package:flutter/widgets.dart';",
    ),
    'domain importa dart:io': (entity, "import 'dart:io';"),
    'domain importa dart:ui': (entity, "import 'dart:ui';"),
    'domain importa plugin': (entity, "import 'package:qr/qr.dart';"),
    'domain importa data': (entity, "import '../data/repo.dart';"),
    'domain importa presentation': (
      entity,
      "import '../presentation/screen.dart';",
    ),
    'domain importa l10n': (entity, "import '../../../l10n/strings.dart';"),
    'domain importa core que não é puro': (
      entity,
      "import '../../../core/database/db.dart';",
    ),
    'domain chega a Flutter por core': (
      'core/failure.dart',
      "import 'package:flutter/widgets.dart';",
    ),
    'data importa presentation': (
      repo,
      "import '../presentation/screen.dart';",
    ),
    'módulo importa outro': (screen, "import '../../b/domain/entity.dart';"),
    'módulo importa app': (screen, "import '../../../app/registry.dart';"),
    'core importa módulo': ('core/result.dart', "import '../$entity';"),
    'core importa app': (
      'core/result.dart',
      "import 'package:app/app/registry.dart';",
    ),
    'shared importa módulo': ('shared/w.dart', "import '../$entity';"),
    'main importa data': ('main.dart', "import '$repo';"),
    'arquivo solto no módulo': ('features/a/module.dart', ''),
  };

  for (final (name, barrels) in [
    (
      'core que reexporta o banco',
      {'core/x.dart': "export 'database/db.dart';"},
    ),
    (
      'shared que reexporta o sqflite',
      {'shared/x.dart': "export 'package:sqflite/sqflite.dart';"},
    ),
    (
      'reexportação em cadeia',
      {
        'shared/x.dart': "export '../core/y.dart';",
        'core/y.dart': "export 'database/db.dart';",
      },
    ),
  ]) {
    test('detecta: presentation chega ao banco por $name', () {
      final entry = barrels.keys.first;
      final sources = {
        ...valid,
        ...barrels,
        screen: "import '../../../$entry';",
      };

      expect(findViolations(sources), [contains('a tela não acessa o banco')]);
    });
  }

  test('detecta: pasta nova no topo de lib/', () {
    expect(findViolations({...valid, 'utils/x.dart': ''}), isNotEmpty);
  });

  for (final path in [
    screen,
    entity,
    'features/a/a_module.dart',
    'core/barrel.dart',
    'shared/w.dart',
    'main.dart',
  ]) {
    for (final implementation in [
      'system_file_sharer.dart',
      'temporary_exported_files.dart',
    ]) {
      test('detecta: $path importa $implementation', () {
        final source = "import 'package:app/core/sharing/$implementation';";

        expect(
          findViolations({...valid, path: source}),
          contains(endsWith('só app/ conhece as implementações')),
        );
      });
    }
  }

  test('em core/, uma implementação pode se apoiar em outra', () {
    const source = "import '../sharing/temporary_exported_files.dart';";

    expect(
      findViolations({...valid, 'core/files/temporary_files.dart': source}),
      isEmpty,
    );
    expect(findViolations({...valid, 'core/files/outro.dart': source}), [
      contains('só app/ conhece as implementações'),
    ]);
  });

  for (final path in [screen, 'shared/w.dart', 'main.dart']) {
    test('detecta: $path chama a ponte de fotos', () {
      const source = "import 'package:app/core/photos/photos.g.dart';";

      expect(
        findViolations({...valid, path: source}),
        contains(endsWith('só app/ conhece as implementações')),
      );
    });
  }

  for (final MapEntry(key: name, value: (path, source)) in broken.entries) {
    test('detecta: $name', () {
      expect(findViolations({...valid, path: source}), isNotEmpty);
    });
  }
}
