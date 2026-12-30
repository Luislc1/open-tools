// A ligação do digitalizador, pelo menu de verdade, com as peças falsas.
import 'dart:async';

import 'package:app/core/photos/photo_picker.dart';
import 'package:app/features/doc_scanner/doc_scanner_module.dart';
import 'package:app/features/doc_scanner/domain/scan_export.dart';
import 'package:app/features/doc_scanner/domain/scan_session.dart';
import 'package:app/features/doc_scanner/presentation/crop/crop_screen.dart';
import 'package:app/features/doc_scanner/presentation/import/import_refusals.dart';
import 'package:app/features/doc_scanner/presentation/import/import_screen.dart';
import 'package:app/features/doc_scanner/presentation/review/review_screen.dart';
import 'package:app/shared/widgets/plate.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/doc_scanner/presentation/review/review_support.dart';
import '../features/doc_scanner/presentation/support.dart';
import '../features/doc_scanner/support/fakes.dart';
import '../support/pump_app.dart';

class _Fakes {
  final camera = FakeDocumentCamera();
  final processor = PathPageProcessor()..corners = inset(0.1);
  final picker = FakePhotoPicker();
  final sharer = FakeSharer();
  final files = FakeFiles();
  final exporters = <FakeScanExporter>[];
  int settingsOpened = 0;
  int cleaned = 0;
  int resumed = 0;

  DocScannerModule module() => DocScannerModule(
    camera: camera,
    processor: processor,
    newExporter: () {
      exporters.add(FakeScanExporter());
      return exporters.last;
    },
    picker: picker,
    sharer: sharer,
    files: files,
    openSettings: () => settingsOpened++,
    cleanUp: () async => cleaned++,
    resume: () async => resumed++,
  );
}

/// Sem esperar assentar: atrás da folha e da importação, a revisão mostra um
/// indicador que não para.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _tapText(WidgetTester tester, String text) async {
  final finder = find.text(text).last;
  await tester.ensureVisible(finder);
  await _settle(tester);
  await tester.tap(finder);
  await _settle(tester);
}

Future<_Fakes> _pump(WidgetTester tester, [_Fakes? given]) async {
  final fakes = given ?? _Fakes();
  useScreen(tester);
  await pumpApp(tester, modules: [fakes.module()]);
  return fakes;
}

Future<void> _shortcut(WidgetTester tester, String label) async {
  final finder = find.descendant(
    of: find.byType(Plate),
    matching: find.text(label),
  );
  await tester.ensureVisible(finder);
  await _settle(tester);
  await tester.tap(finder);
  await _settle(tester);
}

ScannerReviewScreen _review(WidgetTester tester) =>
    tester.widget(find.byType(ScannerReviewScreen, skipOffstage: false));

void main() {
  setUpAll(loadAppFont);

  testWidgets('o atalho Câmera fotografa e liga as peças do módulo', (
    tester,
  ) async {
    final fakes = await _pump(tester);
    expect(
      find.text('Para fotografar folhas e salvar em PDF ou JPEG'),
      findsOneWidget,
    );

    await _shortcut(tester, 'Câmera');

    expect(find.text('1 página'), findsOneWidget);
    final screen = _review(tester);
    expect(screen.camera, same(fakes.camera));
    expect(screen.processor, same(fakes.processor));
    expect(screen.sharer, same(fakes.sharer));
    expect(screen.files, same(fakes.files));
    expect(fakes.exporters, hasLength(1));
    screen.onOpenSettings!();
    expect(fakes.settingsOpened, 1);
  });

  testWidgets('cada digitalização aberta tem o seu exportador', (tester) async {
    final fakes = await _pump(tester);
    fakes.camera.paths = const [];

    // Desistir da primeira captura volta ao menu.
    await _shortcut(tester, 'Câmera');
    await _shortcut(tester, 'Câmera');

    expect(find.byType(ScannerReviewScreen), findsNothing);
    expect(fakes.exporters, hasLength(2));
    expect(_shortcutNames(), findsOneWidget);
  });

  testWidgets('o atalho Fotos pergunta a origem, sem pedir a câmera', (
    tester,
  ) async {
    final fakes = await _pump(tester);
    fakes.camera.gate = Completer<void>();
    fakes.processor.found[photoPath(2)] = ScanCorners.full;

    await _shortcut(tester, 'Fotos');
    expect(find.text('De onde vêm as fotos?'), findsOneWidget);
    await _tapText(tester, 'Da galeria');

    expect(fakes.picker.sources, [PhotoSource.gallery]);
    expect(find.text('2 páginas'), findsOneWidget);
    // O filtro que a importação sugere, aplicado uma vez pela revisão.
    expect(find.text('1 · Realçar'), findsOneWidget);
    expect(find.text('2 · Original'), findsOneWidget);
    expect(fakes.processor.discarded, isEmpty);
  });

  testWidgets('desistir da origem no atalho Fotos volta ao menu', (
    tester,
  ) async {
    await _pump(tester);

    await _shortcut(tester, 'Fotos');
    await _tapText(tester, 'Cancelar');

    expect(find.byType(ScannerReviewScreen), findsNothing);
    expect(_shortcutNames(), findsOneWidget);
  });

  testWidgets('a importação recebe as páginas que já existem e as recusas '
      'aparecem até o "Entendi"', (tester) async {
    final fakes = await _pump(tester);
    fakes.processor.failures[photoPath(2)] = const ScanImageRejected(
      ScanImageProblem.unsupportedFormat,
    );
    await _shortcut(tester, 'Câmera');

    await _tapText(tester, 'Adicionar fotos');
    await tester.tap(find.text('Dos arquivos'));
    await _settle(tester);

    expect(fakes.picker.sources, [PhotoSource.files]);
    expect(find.byType(ImportRefusals), findsOneWidget);
    await _tapText(tester, 'Entendi');
    expect(find.byType(ImportRefusals), findsNothing);
    expect(find.text('2 páginas'), findsOneWidget);
    expect(find.byType(ImportScreen), findsNothing);
  });

  testWidgets('a escolha que passa do limite avisa quantas ainda cabem', (
    tester,
  ) async {
    final fakes = await _pump(tester);
    fakes.camera.paths = paths(ScanSession.maxPages - 1);
    await _shortcut(tester, 'Câmera');

    await tester.scrollUntilVisible(
      find.text('Adicionar fotos'),
      2000,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Adicionar fotos'));
    await _settle(tester);
    await tester.tap(find.text('Da galeria'));
    await _settle(tester);

    expect(find.textContaining('100 páginas'), findsWidgets);
    await _tapText(tester, 'Entendi');
    expect(fakes.picker.discarded, {photoPath(1), photoPath(2)});
  });

  testWidgets('sem páginas, "Fotografar" da importação abre a câmera e '
      'desistir fica na revisão', (tester) async {
    final fakes = await _pump(tester);
    fakes.picker.picked = copies(1);
    fakes.processor.failures[photoPath(1)] = const ScanImageRejected(
      ScanImageProblem.unreadable,
    );
    fakes.camera.paths = const [];

    await _shortcut(tester, 'Fotos');
    await _tapText(tester, 'Da galeria');
    await _tapText(tester, 'Fotografar');

    expect(find.byType(ScannerReviewScreen), findsOneWidget);
    expect(find.text('Nenhuma página'), findsOneWidget);
  });

  testWidgets('a foto da câmera pedida pela importação entra realçada', (
    tester,
  ) async {
    final fakes = await _pump(tester);
    fakes.picker.picked = copies(1);
    fakes.processor.failures[photoPath(1)] = const ScanImageRejected(
      ScanImageProblem.unreadable,
    );

    await _shortcut(tester, 'Fotos');
    await _tapText(tester, 'Da galeria');
    await _tapText(tester, 'Fotografar');

    expect(find.text('1 · Realçar'), findsOneWidget);
  });

  testWidgets('se a tela sai com o aviso aberto, as cópias são descartadas', (
    tester,
  ) async {
    final fakes = await _pump(tester);
    fakes.processor.failures[photoPath(2)] = const ScanImageRejected(
      ScanImageProblem.unreadable,
    );
    await _shortcut(tester, 'Câmera');
    await _tapText(tester, 'Adicionar fotos');
    await tester.tap(find.text('Da galeria'));
    await _settle(tester);
    expect(find.byType(ImportRefusals), findsOneWidget);

    GoRouter.of(tester.element(find.byType(ImportRefusals))).go('/');
    await _settle(tester);

    expect(find.byType(ScannerReviewScreen), findsNothing);
    expect(fakes.processor.discarded, contains(photoPath(1)));
  });

  testWidgets('"Cantos" abre o ajuste com o processador do módulo', (
    tester,
  ) async {
    final fakes = await _pump(tester);
    await _shortcut(tester, 'Câmera');

    await _tapText(tester, '1 · Realçar');
    await tester.tap(find.text('Cantos'));
    // A foto falsa não decodifica: a tela abre sem assentar.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    final crop = tester.widget<CropScreen>(find.byType(CropScreen));
    expect(crop.processor, same(fakes.processor));
  });

  testWidgets('o módulo repassa a limpeza e a volta do app', (tester) async {
    final fakes = _Fakes();
    final module = fakes.module();

    await module.cleanUpAtStartup();
    await module.onResume();

    expect((fakes.cleaned, fakes.resumed), (1, 1));
  });
}

Finder _shortcutNames() =>
    find.descendant(of: find.byType(Plate), matching: find.text('Câmera'));
