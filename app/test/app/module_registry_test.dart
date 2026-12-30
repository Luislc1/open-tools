import 'dart:io';

import 'package:app/app/module_registry.dart';
import 'package:app/core/database/app_database.dart';
import 'package:app/core/failure.dart';
import 'package:app/core/module/tool_module.dart';
import 'package:app/core/result.dart';
import 'package:app/core/storage/private_folder.dart';
import 'package:app/features/pdf_tools/data/files/pdf_temporary_files.dart';
import 'package:app/features/qr_generator/data/export/qr_file_exporter.dart';
import 'package:app/features/qr_generator/domain/qr_exporter.dart';
import 'package:app/features/qr_generator/domain/qr_matrix.dart';
import 'package:app/features/qr_generator/domain/qr_style.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _NoFolder implements PrivateFolder {
  @override
  Future<Result<String>> path() async => const Err(StorageFailure());
}

/// As ligações do módulo de verdade com os arquivos, em pastas de teste.
void main() {
  late Directory exports;
  late Directory temporary;
  late DateTime now;
  late QrFileExporter exporter;
  late ToolModule module;

  setUp(() async {
    final root = await Directory.systemTemp.createTemp('registry_');
    addTearDown(() => root.delete(recursive: true));
    exports = Directory('${root.path}/exportados');
    temporary = await Directory('${root.path}/tmp').create();
    now = DateTime(2026);
    exporter = QrFileExporter(directory: () async => exports, now: () => now);
    // O seletor de logo guarda as cópias na pasta temporária do sistema.
    module = IOOverrides.runZoned(
      () => registeredModules(
        AppDatabase(
          factory: databaseFactoryFfi,
          path: () async => const Err(StorageFailure()),
          migrations: () => const [],
        ),
        _NoFolder(),
        exporter: exporter,
      ).firstWhere((m) => m.id == 'qr'),
      getSystemTempDirectory: () => temporary,
    );
  });

  Future<File> export() async {
    final result = await exporter.export(
      matrix: QrMatrix(size: 21, modules: List.filled(21 * 21, true)),
      style: const QrStyle(),
      format: QrExportFormat.png,
      width: 512,
    );
    final file = (result as Ok<ExportedFile>).value;
    exporter.discardLater(file.path);
    return File(file.path);
  }

  test('na abertura, apaga os exportados e as cópias do logo', () async {
    final exported = await export();
    final copy = File('${temporary.path}/image_picker_ficticio.jpg')
      ..writeAsStringSync('x');

    await module.cleanUpAtStartup();

    expect(exported.existsSync(), isFalse);
    expect(copy.existsSync(), isFalse);
  });

  test('ao voltar, apaga o entregue só depois de 10 minutos', () async {
    final exported = await export();

    now = now.add(const Duration(minutes: 9, seconds: 59));
    await module.onResume();
    expect(exported.existsSync(), isTrue);

    now = now.add(const Duration(seconds: 1));
    await module.onResume();
    expect(exported.existsSync(), isFalse);
  });

  group('PDF', () {
    late PdfTemporaryFiles files;
    late ToolModule pdf;

    setUp(() {
      files = PdfTemporaryFiles(temporary: temporary, now: () => now);
      // O seletor procura as sobras na pasta temporária do sistema.
      pdf = IOOverrides.runZoned(
        () => registeredModules(
          AppDatabase(
            factory: databaseFactoryFfi,
            path: () async => const Err(StorageFailure()),
            migrations: () => const [],
          ),
          _NoFolder(),
          exporter: exporter,
          pdfFiles: files,
        ).firstWhere((m) => m.id == 'pdf'),
        getSystemTempDirectory: () => temporary,
      );
    });

    Future<File> generate() async =>
        File(await files.newFilePath('pdf'))..writeAsStringSync('x');

    test('na abertura, apaga os temporários e as sobras do seletor', () async {
      final generated = await generate();
      final inbox = await Directory('${temporary.path}/com.luis.opentool-Inbox')
          .create();

      await pdf.cleanUpAtStartup();

      expect(generated.existsSync(), isFalse);
      expect(inbox.existsSync(), isFalse);
    });

    test('ao voltar, apaga o entregue só depois de 10 minutos', () async {
      final shared = await generate();
      files.discardLater(shared.path);

      now = now.add(const Duration(minutes: 9, seconds: 59));
      await pdf.onResume();
      expect(shared.existsSync(), isTrue);

      now = now.add(const Duration(seconds: 1));
      await pdf.onResume();
      expect(shared.existsSync(), isFalse);
    });
  });
}
