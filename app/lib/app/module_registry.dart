import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:path_provider/path_provider.dart';

import '../core/database/app_database.dart';
import '../core/files/temporary_files.dart';
import '../core/module/tool_module.dart';
import '../core/photos/system_photo_picker.dart';
import '../core/sharing/file_sharer.dart';
import '../core/sharing/system_file_sharer.dart';
import '../core/storage/private_folder.dart';
import '../features/doc_scanner/data/camera/app_settings.dart';
import '../features/doc_scanner/data/camera/apple_document_camera.dart';
import '../features/doc_scanner/data/export/apple_scan_exporter.dart';
import '../features/doc_scanner/data/processing/apple_page_processor.dart';
import '../features/doc_scanner/doc_scanner_module.dart';
import '../features/doc_scanner/domain/document_camera.dart';
import '../features/pdf_tools/data/files/pdf_temporary_files.dart';
import '../features/pdf_tools/data/images/apple_image_pdf_builder.dart';
import '../features/pdf_tools/data/images/apple_image_thumbnailer.dart';
import '../features/pdf_tools/data/picker/system_pdf_file_picker.dart';
import '../features/pdf_tools/data/reader/apple_pdf_reader.dart';
import '../features/pdf_tools/data/writer/apple_pdf_writer.dart';
import '../features/pdf_tools/pdf_tools_module.dart';
import '../features/qr_generator/data/encoding/qr_package_encoder.dart';
import '../features/qr_generator/data/export/qr_file_exporter.dart';
import '../features/qr_generator/data/history/history_migrations.dart';
import '../features/qr_generator/data/history/shared_preferences_history_preference.dart';
import '../features/qr_generator/data/history/sqlite_history_repository.dart';
import '../features/qr_generator/data/logo/gallery_logo_picker.dart';
import '../features/qr_generator/data/readability/apple_qr_readability_checker.dart';
import '../features/qr_generator/data/readability/exporting_appearance_check.dart';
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
/// [sharer] troca a folha do iPhone, [openDocuments], o seletor de arquivos,
/// e [scanCamera], a câmera, no teste de integração. [exporter], [pdfFiles] e
/// [scanFiles] trocam as pastas temporárias nos testes.
List<ToolModule> registeredModules(
  AppDatabase database,
  PrivateFolder folder, {
  FileSharer? sharer,
  QrFileExporter? exporter,
  OpenDocuments? openDocuments,
  PdfTemporaryFiles? pdfFiles,
  TemporaryFiles? scanFiles,
  DocumentCamera? scanCamera,
}) {
  final fileSharer = sharer ?? SystemFileSharer();
  return [
    _qrGenerator(
      database,
      folder,
      fileSharer,
      // Os arquivos exportados ficam em uma subpasta temporária só deles.
      exporter ??
          QrFileExporter(
            directory: () async =>
                Directory('${(await getTemporaryDirectory()).path}/qr_export'),
          ),
    ),
    _pdfTools(
      fileSharer,
      pdfFiles ?? PdfTemporaryFiles(),
      openDocuments ?? openFiles,
    ),
    _docScanner(
      fileSharer,
      scanFiles ?? scanTemporaryFiles(),
      openDocuments ?? openFiles,
      scanCamera,
    ),
  ];
}

ToolModule _docScanner(
  FileSharer sharer,
  TemporaryFiles files,
  OpenDocuments openDocuments,
  DocumentCamera? camera,
) {
  // Uma pasta só para a câmera, o seletor, o processamento, a exportação e a
  // limpeza. O seletor é um só: ele enfileira os pedidos.
  final picker = SystemPhotoPicker(files: files, openDocuments: openDocuments);
  return DocScannerModule(
    camera: camera ?? AppleDocumentCamera(files: files),
    processor: ApplePageProcessor(files: files),
    newExporter: () => AppleScanExporter(files: files),
    picker: picker,
    sharer: sharer,
    files: files,
    openSettings: () => unawaited(openAppSettings()),
    cleanUp: picker.cleanUp,
    resume: files.deleteExpiredFiles,
  );
}

ToolModule _pdfTools(
  FileSharer sharer,
  PdfTemporaryFiles files,
  OpenDocuments openDocuments,
) {
  // A mesma pasta para quem grava, quem escolhe e as telas que descartam. O
  // seletor é um só: ele enfileira os pedidos.
  final picker = SystemPdfFilePicker(
    files: files,
    openDocuments: openDocuments,
  );
  return PdfToolsModule(
    picker: picker,
    reader: ApplePdfReader(),
    writer: ApplePdfWriter(files: files),
    builder: AppleImagePdfBuilder(files: files),
    thumbnailer: AppleImageThumbnailer(),
    sharer: sharer,
    files: files,
    cleanUp: picker.cleanUp,
    resume: files.deleteExpiredFiles,
  );
}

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
