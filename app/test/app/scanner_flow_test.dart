// A ligação do digitalizador, pelo menu de verdade, com as peças falsas.
import 'dart:async';

import 'package:app/core/photos/photo_picker.dart';
import 'package:app/core/result.dart';
import 'package:app/features/doc_scanner/doc_scanner_module.dart';
import 'package:app/features/doc_scanner/domain/scan_export.dart';
import 'package:app/features/doc_scanner/domain/scan_session.dart';
import 'package:app/features/doc_scanner/presentation/crop/crop_screen.dart';
import 'package:app/features/doc_scanner/presentation/import/import_refusals.dart';
import 'package:app/features/doc_scanner/presentation/import/import_screen.dart';
import 'package:app/features/doc_scanner/presentation/review/review_screen.dart';
import 'package:app/features/doc_scanner/presentation/review/review_view_model.dart';
import 'package:app/shared/widgets/plate.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../features/doc_scanner/presentation/review/review_support.dart';
import '../features/doc_scanner/presentation/support.dart';
import '../features/doc_scanner/support/fakes.dart';
import '../support/pump_app.dart';

class _Camera extends FakeDocumentCamera {
  int calls = 0;

  @override
  Future<Result<List<String>>> scan() {
    calls++;
    return super.scan();
  }
}

class _Fakes {
  final camera = _Camera();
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
    expect(find.text('1 · Cores vivas'), findsOneWidget);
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

  testWidgets('a foto da câmera pedida pela importação entra em Cores vivas', (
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

    expect(find.text('1 · Cores vivas'), findsOneWidget);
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

    await _tapText(tester, '1 · Cores vivas');
    await tester.tap(find.text('Cantos'));
    // A foto falsa não decodifica: a tela abre sem assentar.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    final crop = tester.widget<CropScreen>(find.byType(CropScreen));
    expect(crop.processor, same(fakes.processor));

    // O recorte que o ajuste devolve vale para a página.
    Navigator.of(tester.element(find.byType(CropScreen)))
        .pop(crop.page.copyWith(corners: inset(0.2)));
    await _settle(tester);
    final viewModel = tester
        .element(find.text('Cantos'))
        .read<ScannerViewModel>();
    expect(viewModel.pages.single.corners, inset(0.2));
  });

  testWidgets('abrir /scanner não chama a câmera', (tester) async {
    final fakes = await _pump(tester);

    unawaited(
      GoRouter.of(tester.element(find.byType(Plate))).push<void>('/scanner'),
    );
    await _settle(tester);

    expect(find.text('Nenhuma página'), findsOneWidget);
    expect(fakes.camera.calls, 0);
  });

  testWidgets('sem câmera, "Escolher nos arquivos" abre os arquivos', (
    tester,
  ) async {
    final fakes = await _pump(tester);
    fakes.camera.failure = const ScanCameraUnavailable();

    await _shortcut(tester, 'Câmera');
    await _tapText(tester, 'Escolher nos arquivos');

    expect(fakes.picker.sources, [PhotoSource.files]);
    expect(find.text('2 páginas'), findsOneWidget);
  });

  testWidgets('com a folha de origem aberta, nada diz que está gravando', (
    tester,
  ) async {
    await _pump(tester);

    await _shortcut(tester, 'Fotos');

    expect(find.text('De onde vêm as fotos?'), findsOneWidget);
    expect(find.text('Gravando as páginas'), findsNothing);
    await _tapText(tester, 'Cancelar');

    await _shortcut(tester, 'Câmera');
    await _tapText(tester, 'Adicionar fotos');
    expect(find.text('Gravando as páginas'), findsNothing);
  });

  testWidgets('as páginas aceitas já estão atrás do painel de recusas, e o '
      'toque duplo não fecha a revisão', (tester) async {
    final fakes = await _pump(tester);
    fakes.processor.failures[photoPath(2)] = const ScanImageRejected(
      ScanImageProblem.unreadable,
    );

    await _shortcut(tester, 'Fotos');
    await _tapText(tester, 'Da galeria');

    final panel = tester.widget<ImportRefusals>(find.byType(ImportRefusals));
    expect(panel.othersStayed, isTrue);
    expect(find.text('1 página'), findsOneWidget);
    expect(find.text('Nenhuma página'), findsNothing);

    await tester.tap(find.text('Entendi'));
    await tester.tap(find.text('Entendi'), warnIfMissed: false);
    await _settle(tester);

    expect(find.byType(ImportRefusals), findsNothing);
    expect(find.byType(ScannerReviewScreen), findsOneWidget);
  });

  testWidgets('com páginas, os Ajustes só abrem depois do aviso', (
    tester,
  ) async {
    final fakes = await _pump(tester);
    await _shortcut(tester, 'Câmera');
    fakes.camera.failure = const ScanPermissionDenied();
    await _tapText(tester, 'Fotografar mais');

    expect(find.textContaining('não exportada se perde'), findsOneWidget);
    await _tapText(tester, 'Abrir os Ajustes');
    expect(find.text('Abrir os Ajustes?'), findsOneWidget);
    await _tapText(tester, 'Continuar revisando');
    expect(fakes.settingsOpened, 0);

    await _tapText(tester, 'Abrir os Ajustes');
    await _tapText(tester, 'Abrir os Ajustes');
    expect(fakes.settingsOpened, 1);
  });

  testWidgets('sem páginas, os Ajustes abrem direto', (tester) async {
    final fakes = await _pump(tester);
    fakes.camera.failure = const ScanPermissionDenied();

    await _shortcut(tester, 'Câmera');
    await _tapText(tester, 'Abrir os Ajustes');

    expect(find.text('Abrir os Ajustes?'), findsNothing);
    expect(fakes.settingsOpened, 1);
  });

  testWidgets('o leitor de tela distingue os dois atalhos', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester);

    for (final label in [
      'Fotografar com a câmera',
      'Digitalizar fotos já tiradas, da galeria ou dos arquivos',
    ]) {
      expect(
        tester.getSemantics(find.bySemanticsLabel(label)),
        isSemantics(label: label, isButton: true, hasTapAction: true),
      );
    }
    semantics.dispose();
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
