import 'dart:io';

import 'package:app/core/database/app_database.dart';
import 'package:app/core/database/migration.dart';
import 'package:app/core/failure.dart';
import 'package:app/core/result.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const first = MigrationSet('a', [
  Migration(1, ['CREATE TABLE a_item (name TEXT)']),
  Migration(2, ['ALTER TABLE a_item ADD COLUMN size INTEGER']),
]);
const later = MigrationSet('b', [
  Migration(1, ['CREATE TABLE b_item (name TEXT)']),
]);

void main() {
  late Directory directory;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('banco');
  });
  tearDown(() => directory.delete(recursive: true));

  AppDatabase build(List<MigrationSet> sets) {
    final database = AppDatabase(
      factory: databaseFactoryFfi,
      path: () async => Ok('${directory.path}/test.db'),
      migrations: () => sets,
    );
    addTearDown(database.close);
    return database;
  }

  Future<Database> open(AppDatabase database) async =>
      (await database.open() as Ok<Database>).value;

  Future<List<String>> applied(Database database) async => [
    for (final row in await database.query(
      'schema_migrations',
      orderBy: 'owner, version',
    ))
      '${row['owner']}${row['version']}',
  ];

  test('na abertura, apaga com zeros e não usa disco temporário', () async {
    final before = build([first]);
    for (var opening = 0; opening < 2; opening++) {
      final database = await open(before);
      final secure = await database.rawQuery('PRAGMA secure_delete');
      final temp = await database.rawQuery('PRAGMA temp_store');
      expect(secure.single.values.single, 1);
      expect(temp.single.values.single, 2, reason: 'MEMORY');
      await before.close();
    }
  });

  test('aplica em ordem e não repete ao reabrir', () async {
    final before = build([first]);
    final database = await open(before);
    await database.insert('a_item', {'name': 'x', 'size': 1});
    await before.close();

    final reopened = await open(build([first]));

    expect(await applied(reopened), ['a1', 'a2']);
    expect(await reopened.query('a_item'), hasLength(1));
  });

  test('módulo que entra depois começa do 1 sem colidir', () async {
    // `later` vem antes na lista e tem versão menor que a já aplicada.
    final before = build([first]);
    await (await open(before)).insert('a_item', {'name': 'x'});
    await before.close();

    final database = await open(build([later, first]));

    expect(await applied(database), ['a1', 'a2', 'b1']);
    expect(await database.query('b_item'), isEmpty);
    expect(await database.query('a_item'), hasLength(1));
  });

  test('aplica só a versão nova de um dono existente', () async {
    final before = build([
      MigrationSet('a', [first.migrations.first]),
      later,
    ]);
    await open(before);
    await before.close();

    final database = await open(build([first, later]));

    expect(await applied(database), ['a1', 'a2', 'b1']);
  });

  test('não reaplica quando um módulo sai e volta', () async {
    for (final sets in [
      [first, later],
      [first],
    ]) {
      final database = build(sets);
      await open(database);
      await database.close();
    }

    final database = await open(build([first, later]));

    expect(await applied(database), ['a1', 'a2', 'b1']);
  });

  test(
    'falha desfaz tudo, vira StorageFailure e permite tentar de novo',
    () async {
      var sets = [
        first,
        const MigrationSet('b', [
          Migration(1, ['CREATE TABLE b_item (name TEXT)', 'isto não é SQL']),
        ]),
      ];
      final database = AppDatabase(
        factory: databaseFactoryFfi,
        path: () async => Ok('${directory.path}/test.db'),
        migrations: () => sets,
      );
      addTearDown(database.close);

      final failed = await database.open();
      expect((failed as Err<Database>).failure, isA<StorageFailure>());

      sets = [first, later];
      final recovered = await open(database);
      expect(await applied(recovered), ['a1', 'a2', 'b1']);
    },
  );

  test('chamadas simultâneas abrem uma vez só', () async {
    final database = build([first]);

    final results = await Future.wait([open(database), open(database)]);

    expect(identical(results[0], results[1]), isTrue);
  });

  test('falha na primeira abertura não deixa tabela nenhuma', () async {
    final database = build(const [
      MigrationSet('a', [
        Migration(1, ['CREATE TABLE a_item (n TEXT)']),
      ]),
      MigrationSet('b', [
        Migration(1, ['CREATE TABLE b_item (n TEXT)', 'isto não é SQL']),
      ]),
    ]);

    expect(await database.open(), isA<Err<Database>>());

    final raw = await databaseFactoryFfi.openDatabase(
      '${directory.path}/test.db',
    );
    addTearDown(raw.close);
    expect(await raw.query('sqlite_master'), isEmpty);
  });

  test('uma exceção não fica guardada e é repassada', () async {
    var calls = 0;
    final database = AppDatabase(
      factory: databaseFactoryFfi,
      path: () async {
        if (calls++ == 0) throw Exception('só na primeira vez');
        return Ok('${directory.path}/test.db');
      },
      migrations: () => [first],
    );
    addTearDown(database.close);

    await expectLater(database.open(), throwsException);

    expect(await database.open(), isA<Ok<Database>>());
  });

  test('close depois de uma exceção não a relança', () async {
    final database = AppDatabase(
      factory: databaseFactoryFfi,
      path: () async => throw Exception('sem pasta'),
      migrations: () => [first],
    );

    await expectLater(database.open(), throwsException);

    await expectLater(database.close(), completes);
  });

  test('abrir durante o fechamento entrega um banco aberto', () async {
    final database = build([first]);

    final a = database.open();
    final closing = database.close();
    final b = database.open();

    final closed = (await a as Ok<Database>).value;
    await closing;
    final reopened = (await b as Ok<Database>).value;
    expect(closed.isOpen, isFalse);
    expect(reopened.isOpen, isTrue);
    expect(await reopened.query('a_item'), isEmpty);
  });

  for (final (reason, newer, older) in [
    (
      'um módulo',
      [first, later],
      [
        MigrationSet('a', [first.migrations.first]),
        later,
      ],
    ),
    ('um dono que ficou sem migrações', [first], [const MigrationSet('a', [])]),
  ]) {
    test('recusa banco mais novo que o código de $reason', () async {
      final before = build(newer);
      await open(before);
      await before.close();
      // `c` está pendente e vem antes: também não pode ser aplicada.
      const pending = MigrationSet('c', [
        Migration(1, ['CREATE TABLE c_item (n TEXT)']),
      ]);

      final result = await build([pending, ...older]).open();

      expect((result as Err<Database>).failure, isA<StorageFailure>());
      final raw = await databaseFactoryFfi.openDatabase(
        '${directory.path}/test.db',
      );
      expect(
        await raw.query('sqlite_master', where: "name = 'c_item'"),
        isEmpty,
      );
      expect(await applied(raw), ['a1', 'a2', if (newer.contains(later)) 'b1']);
      await raw.close();
    });
  }

  for (final (reason, sets) in [
    ('dono repetido', [first, first]),
    (
      'versão pulada',
      [
        const MigrationSet('a', [Migration(2, [])]),
      ],
    ),
    (
      'versão repetida',
      [
        const MigrationSet('a', [Migration(1, []), Migration(1, [])]),
      ],
    ),
  ]) {
    test('recusa $reason', () async {
      final database = AppDatabase(
        factory: databaseFactoryFfi,
        path: () async => Ok('${directory.path}/test.db'),
        migrations: () => sets,
      );

      await expectLater(database.open, throwsArgumentError);
    });
  }
}
