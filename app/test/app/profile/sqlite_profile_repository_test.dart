import 'dart:convert';
import 'dart:io';

import 'package:app/app/app_migrations.dart';
import 'package:app/app/profile/profile.dart';
import 'package:app/app/profile/sqlite_profile_repository.dart';
import 'package:app/core/database/app_database.dart';
import 'package:app/core/database/migration.dart';
import 'package:app/core/failure.dart';
import 'package:app/core/result.dart';
import 'package:app/core/storage/private_folder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _Folder implements PrivateFolder {
  _Folder(this.directory);

  final String directory;
  var broken = false;

  @override
  Future<Result<String>> path() async =>
      broken ? const Err(StorageFailure()) : Ok(directory);
}

const _ana = Profile(
  name: 'Ana da Padaria',
  phone: '+55 11 5550-1234',
  email: 'ana@exemplo.com',
);

void main() {
  late Directory directory;
  late _Folder folder;
  late AppDatabase database;
  late SqliteProfileRepository repository;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('perfil');
    folder = _Folder(directory.path);
    database = AppDatabase(
      factory: databaseFactoryFfi,
      path: () async => Ok('${directory.path}/open_tool.db'),
      migrations: () => const [MigrationSet(appMigrationOwner, appMigrations)],
    );
    repository = SqliteProfileRepository(database: database, folder: folder);
  });
  tearDown(() async {
    await database.close();
    await directory.delete(recursive: true);
  });

  Future<Database> raw() async => (await database.open() as Ok<Database>).value;

  Future<Profile> load() async =>
      (await repository.load() as Ok<Profile>).value;

  bool onDisk(String text) {
    final wanted = latin1.decode(utf8.encode(text));
    return directory.listSync().whereType<File>().any(
      (file) => latin1.decode(file.readAsBytesSync()).contains(wanted),
    );
  }

  test('a migração cria uma tabela de uma linha só', () async {
    final db = await raw();

    final columns = await db.rawQuery('PRAGMA table_info(app_profile)');
    expect(columns.map((c) => c['name']), ['id', 'name', 'phone', 'email']);
    await expectLater(
      db.insert('app_profile', {'id': 2}),
      throwsA(isA<DatabaseException>()),
    );
  });

  test('começa vazio, guarda, troca e apaga', () async {
    expect(await load(), Profile.empty);

    await repository.save(_ana);
    expect(await load(), _ana);
    await database.close();
    expect(await load(), _ana);

    const bia = Profile(name: "Bia'; DROP TABLE app_profile; --");
    await repository.save(bia);
    expect(await load(), bia);
    expect(await (await raw()).query('app_profile'), hasLength(1));

    await repository.delete();
    expect(await load(), Profile.empty);
    expect(await (await raw()).query('app_profile'), isEmpty);
  });

  test('salvar um Perfil vazio apaga a linha', () async {
    await repository.save(_ana);

    await repository.save(Profile.empty);

    expect(await (await raw()).query('app_profile'), isEmpty);
  });

  for (final mode in ['DELETE', 'WAL']) {
    test('o que é trocado ou apagado sai dos bytes ($mode)', () async {
      await (await raw()).rawQuery('PRAGMA journal_mode = $mode');
      await repository.save(_ana);
      expect(onDisk('Ana da Padaria'), isTrue);

      await repository.save(const Profile(name: 'Bia'));
      for (final old in [_ana.name, _ana.phone, _ana.email]) {
        expect(onDisk(old), isFalse, reason: old);
      }

      await repository.save(_ana);
      await repository.delete();
      for (final old in [_ana.name, _ana.phone, _ana.email]) {
        expect(onDisk(old), isFalse, reason: old);
      }
    });
  }

  test('sem a pasta privada, nada é lido nem gravado', () async {
    folder.broken = true;

    for (final result in [
      await repository.load(),
      await repository.save(_ana),
      await repository.delete(),
    ]) {
      expect((result as Err).failure, isA<StorageFailure>());
    }
    expect(directory.listSync(), isEmpty);
  });

  test('falha do banco vira StorageFailure, sem o SQL', () async {
    await repository.save(_ana);
    await (await raw()).execute(
      'CREATE TRIGGER block BEFORE DELETE ON app_profile '
      "BEGIN SELECT RAISE(ABORT, 'falha de teste'); END",
    );

    final result = await repository.delete();

    expect((result as Err).failure, isA<StorageFailure>());
    expect(await load(), _ana);
  });

  test('coluna de outro tipo vira campo vazio', () async {
    await (await raw()).execute(
      "INSERT INTO app_profile VALUES (1, x'0102', '190', NULL)",
    );

    expect(await load(), const Profile(phone: '190'));
  });
}
