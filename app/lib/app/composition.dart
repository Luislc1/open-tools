import 'package:sqflite/sqflite.dart';

import '../core/database/app_database.dart';
import '../core/database/migration.dart';
import '../core/result.dart';
import '../core/storage/backup_excluded_folder.dart';
import '../core/storage/private_folder.dart';
import 'app_migrations.dart';
import 'module_registry.dart';
import 'profile/profile.dart';
import 'profile/sqlite_profile_repository.dart';
import 'settings/theme_controller.dart';
import 'settings/theme_preference.dart';
import 'tool_catalog.dart';

const _databaseName = 'open_tool.db';

/// As dependências do app, ligadas em um só lugar.
class AppComposition {
  const AppComposition({
    required this.database,
    required this.privateFolder,
    required this.catalog,
    required this.profileRepository,
    required this.theme,
  });

  final AppDatabase database;

  /// Onde todo arquivo com dado pessoal é gravado.
  final PrivateFolder privateFolder;
  final ToolCatalog catalog;
  final ProfileRepository profileRepository;
  final ThemeController theme;

  /// Apaga o que uma execução anterior deixou nos temporários.
  Future<void> cleanUp() =>
      Future.wait([for (final m in catalog.modules) m.cleanUpAtStartup()]);

  /// Avisa os módulos de que o app voltou à frente.
  Future<void> resume() =>
      Future.wait([for (final m in catalog.modules) m.onResume()]);
}

AppComposition composeApp({
  required DatabaseFactory databaseFactory,
  ModuleRegistry registry = registeredModules,
  PrivateFolder? privateFolder,
  ProfileRepository? profileRepository,
  ThemePreference? themePreference,
}) {
  late final ToolCatalog catalog;
  final folder = privateFolder ?? BackupExcludedFolder();
  final database = AppDatabase(
    factory: databaseFactory,
    path: () async => switch (await folder.path()) {
      Ok(:final value) => Ok('$value/$_databaseName'),
      Err(:final failure) => Err(failure),
    },
    migrations: () => [
      const MigrationSet(appMigrationOwner, appMigrations),
      for (final module in catalog.modules)
        MigrationSet(module.id, module.migrations),
    ],
  );
  catalog = ToolCatalog(registry(database, folder));
  return AppComposition(
    database: database,
    privateFolder: folder,
    catalog: catalog,
    profileRepository:
        profileRepository ??
        SqliteProfileRepository(database: database, folder: folder),
    theme: ThemeController(
      themePreference ?? SharedPreferencesThemePreference(),
    ),
  );
}
