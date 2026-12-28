import 'package:sqflite/sqflite.dart';

import 'migration.dart';

/// Guarda, para cada dono, quais versões já foram aplicadas.
const migrationsTable = 'schema_migrations';

/// Lança [ArgumentError] se os conjuntos forem inválidos (erro de programação).
void validateMigrationSets(List<MigrationSet> sets) {
  final owners = <String>{};
  for (final set in sets) {
    if (!owners.add(set.owner)) {
      throw ArgumentError.value(set.owner, 'owner', 'Dono repetido');
    }
    for (var i = 0; i < set.migrations.length; i++) {
      if (set.migrations[i].version != i + 1) {
        throw ArgumentError.value(
          set.migrations[i].version,
          'version',
          'As versões de "${set.owner}" devem ser 1, 2, 3, em ordem',
        );
      }
    }
  }
}

/// Aplica o que falta em cada conjunto, tudo em uma única transação.
///
/// O `user_version` do SQLite não é usado: ele é um contador único, e um
/// módulo que chegasse depois começaria abaixo dele e nunca seria aplicado.
Future<void> runMigrations(Database database, List<MigrationSet> sets) {
  validateMigrationSets(sets);
  return database.transaction((txn) async {
    await txn.execute(
      'CREATE TABLE IF NOT EXISTS $migrationsTable ('
      'owner TEXT NOT NULL, version INTEGER NOT NULL, '
      'PRIMARY KEY (owner, version))',
    );
    for (final set in sets) {
      final rows = await txn.query(
        migrationsTable,
        columns: ['MAX(version) AS version'],
        where: 'owner = ?',
        whereArgs: [set.owner],
      );
      final applied = rows.first['version'] as int? ?? 0;
      for (final migration in set.migrations.skip(applied)) {
        for (final statement in migration.statements) {
          await txn.execute(statement);
        }
        await txn.insert(migrationsTable, {
          'owner': set.owner,
          'version': migration.version,
        });
      }
    }
  });
}
