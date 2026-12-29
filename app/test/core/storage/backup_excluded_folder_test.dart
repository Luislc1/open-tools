import 'dart:async';
import 'dart:io';

import 'package:app/core/database/app_database.dart';
import 'package:app/core/database/migration.dart';
import 'package:app/core/failure.dart';
import 'package:app/core/result.dart';
import 'package:app/core/storage/backup_excluded_folder.dart';
import 'package:app/core/storage/private_folder.g.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Faz o papel do Swift: cria a pasta e responde o que o teste mandar.
class FakePrivateFolderApi extends Fake implements PrivateFolderApi {
  /// Cada chamada usa a próxima resposta; a última vale para as demais.
  final replies = <Future<bool> Function(String path)>[];
  final paths = <String>[];

  @override
  Future<bool> excludeFromBackup(String path) {
    paths.add(path);
    final reply = replies.length > 1 ? replies.removeAt(0) : replies.single;
    return reply(path);
  }
}

Future<bool> marked(String path) async {
  await Directory(path).create(recursive: true);
  return true;
}

Future<bool> notConfirmed(String path) async {
  await Directory(path).create(recursive: true);
  return false;
}

Future<bool> fails(String code) async => throw PlatformException(code: code);

final storageFailure = isA<Err<String>>().having(
  (r) => r.failure,
  'failure',
  isA<StorageFailure>(),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory support;
  late FakePrivateFolderApi api;

  setUp(() async {
    support = await Directory.systemTemp.createTemp('suporte');
    api = FakePrivateFolderApi();
  });
  tearDown(() => support.delete(recursive: true));

  BackupExcludedFolder build({PrivateFolderApi? bridge}) =>
      BackupExcludedFolder(
        api: bridge ?? api,
        supportDirectory: () async => support,
      );

  test('entrega a pasta própria depois de marcada', () async {
    api.replies.add(marked);

    final result = await build().path();

    expect((result as Ok<String>).value, '${support.path}/private_data');
    expect(api.paths, ['${support.path}/private_data']);
  });

  for (final (reason, reply) in [
    ('a criação falha', (String _) => fails('folder-unavailable')),
    ('a marca falha', (String _) => fails('mark-failed')),
    ('a marca não confirma', notConfirmed),
    ('a resposta é malformada', (String _) async => throw TypeError()),
  ]) {
    test('falha quando $reason', () async {
      api.replies.add(reply);

      expect(await build().path(), storageFailure);
    });
  }

  test('falha sem a ponte, como fora do iOS', () async {
    final folder = build(bridge: PrivateFolderApi());

    expect(await folder.path(), storageFailure);
  });

  test('falha quando não há Application Support', () async {
    final folder = BackupExcludedFolder(
      api: api,
      supportDirectory: () async =>
          throw MissingPlatformDirectoryException('sem pasta'),
    );

    expect(await folder.path(), storageFailure);
    expect(api.paths, isEmpty);
  });

  test('chamadas ao mesmo tempo fazem o trabalho uma vez', () async {
    final release = Completer<bool>();
    api.replies.add((_) => release.future);
    final folder = build();

    final first = folder.path();
    final second = folder.path();
    release.complete(true);

    expect(await first, same(await second));
    expect(api.paths, hasLength(1));
  });

  test('não guarda a falha: a próxima chamada tenta de novo', () async {
    api.replies.addAll([(_) => fails('mark-failed'), marked]);
    final folder = build();

    expect(await folder.path(), storageFailure);
    expect(await folder.path(), isA<Ok<String>>());
    expect(api.paths, hasLength(2));
  });

  test('confere a marca de novo a cada chamada', () async {
    api.replies.addAll([marked, notConfirmed]);
    final folder = build();

    expect(await folder.path(), isA<Ok<String>>());
    expect(await folder.path(), storageFailure);
  });

  for (final (reason, reply) in [
    ('a marca falha', (String _) => fails('mark-failed')),
    ('a marca não confirma', notConfirmed),
  ]) {
    test('o banco não é criado quando $reason', () async {
      api.replies.add(reply);
      final folder = build();
      final database = AppDatabase(
        factory: databaseFactoryFfi,
        path: () async => switch (await folder.path()) {
          Ok(:final value) => Ok('$value/test.db'),
          Err(:final failure) => Err(failure),
        },
        migrations: () => const [
          MigrationSet('a', [
            Migration(1, ['CREATE TABLE a_item (name TEXT)']),
          ]),
        ],
      );
      addTearDown(database.close);

      final result = await database.open();

      expect((result as Err<Database>).failure, isA<StorageFailure>());
      expect(support.listSync(recursive: true).whereType<File>(), isEmpty);
    });
  }
}
