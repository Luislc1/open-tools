import '../../../../core/database/migration.dart';

const qrHistoryTable = 'qr_history';

/// Migrações do módulo de QR Code. Só acrescente; nunca edite uma publicada.
const qrHistoryMigrations = <Migration>[
  Migration(1, [
    'CREATE TABLE $qrHistoryTable ('
        'id TEXT NOT NULL PRIMARY KEY, '
        'created_at INTEGER NOT NULL, '
        'type TEXT NOT NULL, '
        'content TEXT NOT NULL, '
        'style TEXT NOT NULL, '
        'logo_path TEXT)',
    'CREATE INDEX ${qrHistoryTable}_created_at '
        'ON $qrHistoryTable (created_at)',
  ]),
];
