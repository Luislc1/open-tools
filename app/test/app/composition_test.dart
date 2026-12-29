import 'dart:io';

import 'package:app/app/composition.dart';
import 'package:app/core/database/migration.dart';
import 'package:app/core/result.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/fake_tool_module.dart';

void main() {
  test('um módulo pode abrir o banco enquanto é montado', () async {
    final directory = await Directory.systemTemp.createTemp('registro');
    addTearDown(() => directory.delete(recursive: true));
    await databaseFactoryFfi.setDatabasesPath(directory.path);
    late Future<Result<Database>> opened;
    final composition = composeApp(
      databaseFactory: databaseFactoryFfi,
      registry: (database) {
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
    await databaseFactoryFfi.setDatabasesPath(directory.path);
    final composition = composeApp(
      databaseFactory: databaseFactoryFfi,
      registry: (_) => const [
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
}
