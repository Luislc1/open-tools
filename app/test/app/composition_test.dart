import 'dart:io';

import 'package:app/app/composition.dart';
import 'package:app/app/profile/profile.dart';
import 'package:app/core/database/migration.dart';
import 'package:app/core/failure.dart';
import 'package:app/core/result.dart';
import 'package:app/core/storage/private_folder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/fake_tool_module.dart';

class FakePrivateFolder implements PrivateFolder {
  FakePrivateFolder(this.result);

  Result<String> result;

  @override
  Future<Result<String>> path() async => result;
}

void main() {
  test('um módulo pode abrir o banco enquanto é montado', () async {
    final directory = await Directory.systemTemp.createTemp('registro');
    addTearDown(() => directory.delete(recursive: true));
    late Future<Result<Database>> opened;
    final composition = composeApp(
      databaseFactory: databaseFactoryFfi,
      privateFolder: FakePrivateFolder(Ok(directory.path)),
      registry: (database, _) {
        opened = database.open();
        return const [
          FakeToolModule(
            migrations: [
              Migration(1, ['CREATE TABLE fake_item (id INTEGER)']),
            ],
          ),
        ];
      },
    );
    addTearDown(composition.database.close);

    final database = (await opened as Ok<Database>).value;

    expect(await database.query('fake_item'), isEmpty);
  });

  test('o banco aplica as migrações dos módulos registrados', () async {
    final directory = await Directory.systemTemp.createTemp('composicao');
    addTearDown(() => directory.delete(recursive: true));
    final composition = composeApp(
      databaseFactory: databaseFactoryFfi,
      privateFolder: FakePrivateFolder(Ok(directory.path)),
      registry: (_, _) => const [
        FakeToolModule(
          migrations: [
            Migration(1, ['CREATE TABLE fake_item (id INTEGER)']),
          ],
        ),
      ],
    );
    addTearDown(composition.database.close);

    final result = await composition.database.open();

    final database = (result as Ok<Database>).value;
    expect(database.path, '${directory.path}/open_tool.db');
    expect(await database.query('fake_item'), isEmpty);
  });

  test('sem a pasta protegida o banco não é criado, e depois é', () async {
    final directory = await Directory.systemTemp.createTemp('sem_marca');
    addTearDown(() => directory.delete(recursive: true));
    final folder = FakePrivateFolder(const Err(StorageFailure()));
    final composition = composeApp(
      databaseFactory: databaseFactoryFfi,
      privateFolder: folder,
      registry: (_, _) => const [],
    );
    addTearDown(composition.database.close);

    final failed = await composition.database.open();

    expect((failed as Err<Database>).failure, isA<StorageFailure>());
    expect(directory.listSync(), isEmpty);

    folder.result = Ok(directory.path);
    final opened = await composition.database.open();

    expect(opened, isA<Ok<Database>>());
    expect(File('${directory.path}/open_tool.db').existsSync(), isTrue);
    expect(composition.privateFolder, same(folder));
  });

  test('o app composto guarda o Perfil no banco de verdade', () async {
    final directory = await Directory.systemTemp.createTemp('perfil');
    addTearDown(() => directory.delete(recursive: true));
    final composition = composeApp(
      databaseFactory: databaseFactoryFfi,
      privateFolder: FakePrivateFolder(Ok(directory.path)),
      registry: (_, _) => const [],
    );
    addTearDown(composition.database.close);
    const ana = Profile(name: 'Ana Lima', phone: '190');

    final saved = await composition.profileRepository.save(ana);
    final loaded = await composition.profileRepository.load();

    expect(saved, isA<Ok<void>>());
    expect((loaded as Ok<Profile>).value, ana);
  });
}
