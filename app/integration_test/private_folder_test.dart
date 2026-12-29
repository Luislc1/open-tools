import 'dart:io';

import 'package:app/core/database/app_database.dart';
import 'package:app/core/database/migration.dart';
import 'package:app/core/result.dart';
import 'package:app/core/storage/backup_excluded_folder.dart';
import 'package:app/core/storage/private_folder.g.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

/// Precisa do simulador ou de um aparelho iOS. Usa uma pasta de teste, não a
/// do app, apaga o que cria e só grava dados fictícios.
///
/// Confere a marca na pasta. Que o backup a respeita, e a proteção de arquivo
/// com o aparelho bloqueado, o simulador não permite testar.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const timeout = Timeout(Duration(minutes: 1));
  final api = PrivateFolderApi();
  final name = 'private_folder_test_${DateTime.now().microsecondsSinceEpoch}';
  late Directory support;
  late Directory folder;
  late Directory temporary;

  setUpAll(() async {
    support = await getApplicationSupportDirectory();
    folder = Directory('${support.path}/$name');
    temporary = await Directory.systemTemp.createTemp('private_folder_');
  });

  tearDownAll(() async {
    for (final created in [
      folder,
      Directory('${folder.path}_sem_marca'),
      temporary,
    ]) {
      if (await created.exists()) await created.delete(recursive: true);
    }
    final link = Link('${support.path}/${name}_atalho');
    if (await link.exists()) await link.delete();
  });

  AppDatabase open() {
    final private = BackupExcludedFolder(name: name);
    return AppDatabase(
      factory: databaseFactory,
      path: () async => switch (await private.path()) {
        Ok(:final value) => Ok('$value/test.db'),
        Err(:final failure) => Err(failure),
      },
      migrations: () => const [
        MigrationSet('a', [
          Migration(1, ['CREATE TABLE a_item (name TEXT)']),
        ]),
      ],
    );
  }

  Set<String> files() => {
    for (final file in folder.listSync()) file.uri.pathSegments.last,
  };

  testWidgets('pasta marcada antes do banco, também depois de reabrir', (
    tester,
  ) async {
    // Controle: uma pasta comum não tem a marca.
    final unmarked = await Directory('${folder.path}_sem_marca').create();
    expect(await api.isExcludedFromBackup(unmarked.path), isFalse);

    final result = await BackupExcludedFolder(name: name).path();
    expect((result as Ok<String>).value, folder.path);
    expect(await api.isExcludedFromBackup(folder.path), isTrue);
    expect(folder.listSync(), isEmpty);

    var appDatabase = open();
    var database = (await appDatabase.open() as Ok<Database>).value;
    expect(database.path, '${folder.path}/test.db');

    // Os arquivos auxiliares só existem durante o uso: confere com eles vivos.
    await database.rawQuery('PRAGMA journal_mode=DELETE');
    await database.transaction((txn) async {
      await txn.insert('a_item', {'name': 'fictício 1'});
      expect(files(), containsAll(['test.db', 'test.db-journal']));
    });
    await database.rawQuery('PRAGMA journal_mode=WAL');
    await database.insert('a_item', {'name': 'fictício 2'});
    expect(files(), containsAll(['test.db-wal', 'test.db-shm']));
    await Directory('${folder.path}/logos').create();
    expect(await api.isExcludedFromBackup(folder.path), isTrue);

    await appDatabase.close();
    // Lida antes de preparar de novo: a marca ficou gravada.
    expect(await api.isExcludedFromBackup(folder.path), isTrue);

    appDatabase = open();
    database = (await appDatabase.open() as Ok<Database>).value;
    expect(await database.query('a_item'), hasLength(2));
    expect(await api.isExcludedFromBackup(folder.path), isTrue);
    await appDatabase.close();
  }, timeout: timeout);

  testWidgets('recusa pasta fora de Application Support', (tester) async {
    final link = Link('${support.path}/${name}_atalho');
    await link.create(temporary.path);
    final refused = isA<PlatformException>()
        .having((e) => e.code, 'code', 'outside-app-support')
        .having((e) => e.message, 'message', isNull)
        .having((e) => e.details, 'details', isNull);

    for (final path in [
      '${temporary.path}/fora',
      support.path,
      '${support.path}/../fora',
      '${link.path}/fora',
      'relativa',
    ]) {
      await expectLater(
        api.excludeFromBackup(path),
        throwsA(refused),
        reason: path,
      );
    }
    expect(temporary.listSync(), isEmpty);
  }, timeout: timeout);
}
