import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../core/database/app_database.dart';
import '../core/module/tool_module.dart';
import '../core/storage/private_folder.dart';
import '../features/qr_generator/data/encoding/qr_package_encoder.dart';
import '../features/qr_generator/data/export/qr_file_exporter.dart';
import '../features/qr_generator/data/history/history_migrations.dart';
import '../features/qr_generator/data/history/shared_preferences_history_preference.dart';
import '../features/qr_generator/data/history/sqlite_history_repository.dart';
import '../features/qr_generator/data/logo/gallery_logo_picker.dart';
import '../features/qr_generator/data/readability/apple_qr_readability_checker.dart';
import '../features/qr_generator/data/readability/exporting_appearance_check.dart';
import '../features/qr_generator/data/share/system_file_sharer.dart';
import '../features/qr_generator/domain/file_sharer.dart';
import '../features/qr_generator/qr_generator_module.dart';

/// Monta os módulos, entregando a cada um o que ele precisa.
///
/// Um módulo pode chamar `database.open()` ao ser montado: a abertura só lê as
/// migrações depois que o registro termina. Não dá para esperar por ela aqui.
typedef ModuleRegistry = List<ToolModule> Function(
  AppDatabase database,
  PrivateFolder folder,
);

/// Único ponto a alterar para incluir um módulo. A ordem é a do menu.
///
/// [sharer] troca a folha do iPhone no teste de integração, e [exporter], a
/// pasta temporária nos testes.
List<ToolModule> registeredModules(
  AppDatabase database,
  PrivateFolder folder, {
  FileSharer? sharer,
  QrFileExporter? exporter,
}) => [
  _qrGenerator(
    database,
    folder,
    sharer ?? SystemFileSharer(),
    // Os arquivos exportados ficam em uma subpasta temporária só deles.
    exporter ??
        QrFileExporter(
          directory: () async =>
              Directory('${(await getTemporaryDirectory()).path}/qr_export'),
        ),
  ),
];

ToolModule _qrGenerator(
  AppDatabase database,
  PrivateFolder folder,
  FileSharer sharer,
  QrFileExporter exporter,
) {
  // Uma instância de cada: o repositório enfileira as operações e o seletor
  // impede dois pedidos ao mesmo tempo.
  final preference = SharedPreferencesHistoryPreference();
  final picker = GalleryLogoPicker();
  final checker = AppleQrReadabilityChecker();
  return QrGeneratorModule(
    encoder: const QrPackageEncoder(),
    exporter: exporter,
    files: exporter,
    checker: checker,
    appearance: ExportingAppearanceCheck(exporter, checker),
    sharer: sharer,
    picker: picker,
    history: SqliteHistoryRepository(
      database: database,
      folder: folder,
      preference: preference,
    ),
    preference: preference,
    migrations: qrHistoryMigrations,
    resume: exporter.deleteExpiredFiles,
    cleanUp: () async {
      // Uma falha aqui não tem o que mostrar: a próxima abertura tenta de novo.
      await exporter.deleteExportedFiles();
      await picker.deleteLeftoverCopies();
    },
  );
}
