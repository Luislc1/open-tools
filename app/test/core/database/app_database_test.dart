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
      path: () async => '${directory.path}/test.db',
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
        path: () async => '${directory.path}/test.db',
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
        path: () async => '${directory.path}/test.db',
        migrations: () => sets,
      );

      await expectLater(database.open, throwsArgumentError);
    });
  }
}
