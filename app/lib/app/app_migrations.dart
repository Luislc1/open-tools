import '../core/database/migration.dart';

/// Dono das tabelas de `app/`, como a do Perfil.
const appMigrationOwner = 'app';

/// Migrações de `app/`. Só acrescente; nunca edite uma já publicada.
const appMigrations = <Migration>[
  Migration(1, [
    'CREATE TABLE app_profile ('
        'id INTEGER NOT NULL PRIMARY KEY CHECK (id = 1), '
        'name TEXT, phone TEXT, email TEXT)',
  ]),
];
