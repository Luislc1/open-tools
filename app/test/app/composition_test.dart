import 'dart:io';

import 'package:app/app/composition.dart';
import 'package:app/core/database/migration.dart';
import 'package:app/core/result.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/fake_tool_module.dart';

void main() {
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
