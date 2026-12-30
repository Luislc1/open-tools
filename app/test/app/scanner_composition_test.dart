// O digitalizador como `app/` o monta: uma pasta só, limpeza e Ajustes.
import 'dart:io';

import 'package:app/app/module_registry.dart';
import 'package:app/core/database/app_database.dart';
import 'package:app/core/failure.dart';
import 'package:app/core/files/temporary_files.dart';
import 'package:app/core/module/tool_module.dart';
import 'package:app/core/result.dart';
import 'package:app/core/storage/private_folder.dart';
import 'package:app/features/doc_scanner/data/camera/app_settings.dart';
import 'package:app/features/doc_scanner/data/scanner.g.dart';
import 'package:app/features/doc_scanner/domain/scan_export.dart';
import 'package:app/features/doc_scanner/presentation/review/review_screen.dart';
import 'package:app/shared/widgets/plate.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/pump_app.dart';

class _NoFolder implements PrivateFolder {
  @override
  Future<Result<String>> path() async => const Err(StorageFailure());
}

/// Com a temporária do sistema trocada: a limpeza também olha para ela.
T _inTemporary<T>(Directory root, T Function() body) =>
    IOOverrides.runZoned(body, getSystemTempDirectory: () => root);

List<ToolModule> _modules(TemporaryFiles files) => registeredModules(
  AppDatabase(
    factory: databaseFactoryFfi,
    path: () async => const Err(StorageFailure()),
    migrations: () => const [],
  ),
  _NoFolder(),
  scanFiles: files,
);

/// Responde pelo lado nativo, guardando os argumentos.
List<List<Object?>> _native(
  WidgetTester tester,
  String method,
  MessageCodec<Object?> codec,
  Object? Function() answer,
) {
  final calls = <List<Object?>>[];
  final channel = 'dev.flutter.pigeon.app.$method';
  tester.binding.defaultBinaryMessenger.setMockMessageHandler(channel, (
    message,
  ) async {
    calls.add((codec.decodeMessage(message) as List<Object?>?) ?? const []);
    return codec.encodeMessage(<Object?>[answer()]);
  });
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMessageHandler(
      channel,
      null,
    ),
  );
  return calls;
}

void main() {
  setUpAll(loadAppFont);

  testWidgets('câmera, processamento, exportação e telas usam uma pasta só', (
    tester,
  ) async {
    final root = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('scanner_composition_'),
    ))!;
    addTearDown(() => root.deleteSync(recursive: true));
    final files = TemporaryFiles(
      'doc_scanner',
      prefix: 'scan_',
      temporary: root,
    );
    final scans = _native(
      tester,
      'DocumentCameraApi.scan',
      DocumentCameraApi.pigeonChannelCodec,
      () => <String>[],
    );
    final begins = _native(
      tester,
      'ScanExportApi.begin',
      ScanExportApi.pigeonChannelCodec,
      () => null,
    );
    useScreen(tester);
    await pumpApp(tester, modules: _modules(files));
    final shortcut = find.descendant(
      of: find.byType(Plate),
      matching: find.text('Câmera'),
    );
    await tester.ensureVisible(shortcut);
    await tester.pumpAndSettle();
    await tester.tap(shortcut);
    await tester.pump();
    final screen = tester.widget<ScannerReviewScreen>(
      find.byType(ScannerReviewScreen, skipOffstage: false),
    );
    expect(screen.files, same(files));
    final opened = _native(
      tester,
      'AppSettingsApi.open',
      AppSettingsApi.pigeonChannelCodec,
      () => null,
    );
    screen.onOpenSettings!();
    await tester.pump();
    expect(opened, hasLength(1));

    final folder = '${root.path}/doc_scanner';
    final outside = File('${root.path}/scan_fora.jpg')..writeAsStringSync('x');
    await tester.runAsync(() async {
      await screen.camera.scan();
      final inside = await files.newFilePath('jpg');
      File(inside).writeAsStringSync('x');
      await screen.processor.discard([inside, outside.path]);
      expect(File(inside).existsSync(), isFalse);
      final session = (const ScanSession().add([
        ScanInput(inside),
      ]) as Ok<ScanSession>).value;
      // Sem o resto da ponte, a exportação falha depois de começar.
      await screen.exporter.export(
        ScanExportRequest(
          session,
          format: ScanFormat.pdf,
          date: DateTime(2026, 12, 30),
        ),
      );
    });

    expect(outside.existsSync(), isTrue);
    expect(scans.last.first, folder);
    expect(scans.last.last, 'scan_');
    expect(begins.single[1], folder);
    expect(begins.single[2], 'scan_');
  });

  test(
    'a abertura apaga a pasta e as sobras do seletor de documentos',
    () async {
      final root = await Directory.systemTemp.createTemp('scanner_cleanup_');
      addTearDown(() => root.delete(recursive: true));
      final files = TemporaryFiles(
        'doc_scanner',
        prefix: 'scan_',
        temporary: root,
      );

      await _inTemporary(root, () async {
        final scanner = _modules(files).firstWhere((m) => m.id == 'scanner');
        final left = File(await files.newFilePath('jpg'))
          ..writeAsStringSync('x');
        final inbox = Directory('${root.path}/com.exemplo-Inbox')..createSync();

        await scanner.cleanUpAtStartup();

        expect(left.existsSync(), isFalse);
        expect(inbox.existsSync(), isFalse);
      });
    },
  );

  test('a volta do app apaga só o compartilhado que venceu', () async {
    final root = await Directory.systemTemp.createTemp('scanner_resume_');
    addTearDown(() => root.delete(recursive: true));
    var now = DateTime(2026, 12, 30);
    final files = TemporaryFiles(
      'doc_scanner',
      prefix: 'scan_',
      temporary: root,
      now: () => now,
    );
    final scanner = _modules(files).firstWhere((m) => m.id == 'scanner');
    final shared = File(await files.newFilePath('pdf'))..writeAsStringSync('x');
    final working = File(await files.newFilePath('jpg'))
      ..writeAsStringSync('x');
    files.discardLater(shared.path);

    await scanner.onResume();
    expect(shared.existsSync(), isTrue);

    now = now.add(const Duration(minutes: 11));
    await scanner.onResume();

    expect(shared.existsSync(), isFalse);
    expect(working.existsSync(), isTrue);
  });

  testWidgets('abrir os Ajustes chama a ponte sem argumentos', (tester) async {
    final calls = _native(
      tester,
      'AppSettingsApi.open',
      AppSettingsApi.pigeonChannelCodec,
      () => null,
    );

    await tester.runAsync(openAppSettings);

    expect(calls.single, isEmpty);
  });

  testWidgets('sem a ponte, abrir os Ajustes não quebra o app', (tester) async {
    await tester.runAsync(openAppSettings);

    expect(tester.takeException(), isNull);
  });
}
