import 'package:sqflite/sqflite.dart';

import '../core/database/app_database.dart';
import '../core/database/migration.dart';
import 'app_migrations.dart';
import 'module_registry.dart';
import 'tool_catalog.dart';

const _databaseName = 'open_tool.db';

/// As dependências do app, ligadas em um só lugar.
class AppComposition {
  const AppComposition({required this.database, required this.catalog});

  final AppDatabase database;
  final ToolCatalog catalog;
}

AppComposition composeApp({
  required DatabaseFactory databaseFactory,
  ModuleRegistry registry = registeredModules,
}) {
  late final ToolCatalog catalog;
  final database = AppDatabase(
    factory: databaseFactory,
    path: () async =>
        '${await databaseFactory.getDatabasesPath()}/$_databaseName',
    migrations: () => [
      const MigrationSet(appMigrationOwner, appMigrations),
      for (final module in catalog.modules)
        MigrationSet(module.id, module.migrations),
    ],
  );
  catalog = ToolCatalog(registry(database));
  return AppComposition(database: database, catalog: catalog);
}
