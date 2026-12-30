import 'dart:async';

import 'package:app/core/photos/photo_picker.dart';
import 'package:app/features/doc_scanner/presentation/import/import_result.dart';
import 'package:app/features/doc_scanner/presentation/import/import_screen.dart';
import 'package:app/features/doc_scanner/presentation/import/photo_source_sheet.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/pump_app.dart';
import 'support.dart';

void main() {
  setUpAll(loadAppFont);

  late FakePhotoPicker picker;
  late PathPageProcessor processor;

  setUp(() {
    picker = FakePhotoPicker();
    processor = PathPageProcessor();
  });

  Future<Returned<ImportResult>> open(
    WidgetTester tester, {
    int pageCount = 0,
    Brightness brightness = Brightness.light,
    bool settle = true,
  }) => pumpRoute<ImportResult>(
    tester,
    ImportScreen(
      picker: picker,
      processor: processor,
      source: PhotoSource.gallery,
      pageCount: pageCount,
    ),
    brightness: brightness,
    settle: settle,
  );

  void rejectAll() {
    processor.failures[photoPath(1)] = const ScanImageRejected(
      ScanImageProblem.tooLarge,
    );
    processor.failures[photoPath(2)] = const ScanImageRejected(
      ScanImageProblem.unsupportedFormat,
    );
  }

  Future<void> back(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel('Voltar'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('lê as fotos e devolve as páginas', (tester) async {
    useScreen(tester);
    processor.gate = Completer<void>();
    final returned = await open(tester, settle: false);
    expect(find.text('Lendo 2 fotos'), findsOneWidget);
    expect(find.textContaining('Procurando a folha'), findsOneWidget);
    expect(find.bySemanticsLabel('Foto 1, procurando a folha'), findsOneWidget);
    expect(find.textContaining('padaria'), findsNothing);

    processor.gate!.complete();
    await tester.pumpAndSettle();
    expect(returned.value!.photos, hasLength(2));
    expect(picker.discarded, isEmpty);
  });

  testWidgets('desistir fecha sem aviso', (tester) async {
    useScreen(tester);
    picker.picked = const [];
    final returned = await open(tester);
    expect(returned.closed, isTrue);
    expect(returned.value, isNull);
  });

  testWidgets('voltar durante a leitura descarta as cópias', (tester) async {
    useScreen(tester);
    processor.gate = Completer<void>();
    final returned = await open(tester, settle: false);
    await back(tester);
    processor.gate!.complete();
    await tester.pumpAndSettle();
    expect(returned.closed, isTrue);
    expect(returned.value, isNull);
    expect(picker.discarded, {photoPath(1), photoPath(2)});
  });

  testWidgets('nenhuma foto entrou: motivos pelo número', (tester) async {
    useScreen(tester, size: const Size(390, 1100));
    rejectAll();
    final returned = await open(tester);

    expect(find.text('Nenhuma das 2 fotos entrou.'), findsOneWidget);
    expect(find.textContaining('A foto 1 é grande demais'), findsOneWidget);
    expect(find.text('A foto 2 não é JPEG, PNG nem HEIC.'), findsOneWidget);
    expect(find.text('Nenhuma foto entrou'), findsOneWidget);
    expect(find.textContaining('padaria'), findsNothing);
    expect(find.textContaining('/temporario'), findsNothing);

    await tester.tap(find.text('Outras dos arquivos'));
    await tester.pumpAndSettle();
    expect(picker.sources.last, PhotoSource.files);

    await tester.tap(find.text('Fotografar'));
    await tester.pumpAndSettle();
    expect(returned.value!.takePhoto, isTrue);
  });

  testWidgets('escolha maior que o limite diz o motivo', (tester) async {
    useScreen(tester);
    picker.picked = copies(ScanSession.maxPages + 1);
    await open(tester);
    expect(
      find.textContaining('até 100 páginas, e só cabem mais 100'),
      findsOneWidget,
    );
  });

  testWidgets('falha do seletor e nova tentativa', (tester) async {
    useScreen(tester);
    picker.failure = const PickFailed();
    final returned = await open(tester);
    expect(
      find.text('Não deu para abrir as fotos. Tente de novo.'),
      findsOneWidget,
    );
    picker.failure = null;
    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();
    expect(returned.value!.photos, hasLength(2));
  });

  testWidgets('tentar de novo repete a última origem', (tester) async {
    useScreen(tester, size: const Size(390, 1100));
    rejectAll();
    await open(tester);
    picker.failure = const PickFailed();
    await tester.tap(find.text('Outras dos arquivos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();
    expect(picker.sources, [
      PhotoSource.gallery,
      PhotoSource.files,
      PhotoSource.files,
    ]);
  });

  testWidgets('desistir do seletor volta a "Nenhuma foto entrou"', (
    tester,
  ) async {
    useScreen(tester, size: const Size(390, 1100));
    rejectAll();
    final returned = await open(tester);
    for (final giveUp in [
      () => picker.picked = const [],
      () => picker.failure = const PickCancelled(),
    ]) {
      giveUp();
      await tester.tap(find.text('Outras da galeria'));
      await tester.pumpAndSettle();
      expect(returned.closed, isFalse);
      expect(find.text('Nenhuma das 2 fotos entrou.'), findsOneWidget);
      expect(find.text('Fotografar'), findsOneWidget);
    }
  });

  testWidgets('não fecha a tela que está por cima', (tester) async {
    useScreen(tester);
    processor.gate = Completer<void>();
    final returned = await open(tester, settle: false);
    unawaited(
      Navigator.of(
        tester.element(find.byType(ImportScreen)),
      ).push(MaterialPageRoute<void>(builder: (_) => const Text('por cima'))),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    processor.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('por cima'), findsOneWidget);
    expect(returned.closed, isFalse);
  });

  testWidgets('o toque duplo na folha de origem não fecha a tela de baixo', (
    tester,
  ) async {
    useScreen(tester);
    final chosen = <PhotoSource?>[];
    final returned = await pumpRoute<void>(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async =>
                chosen.add(await showPhotoSourceSheet(context)),
            child: const Text('origem'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('origem'));
    await tester.pumpAndSettle();
    final gallery = tester.widget<PrimaryButton>(find.byType(PrimaryButton));
    gallery.onPressed!();
    gallery.onPressed!();
    await tester.pumpAndSettle();
    expect(chosen, [PhotoSource.gallery]);
    expect(returned.closed, isFalse);
    expect(find.text('origem'), findsOneWidget);
  });

  testWidgets('com Reduzir Movimento, o andamento fica parado', (tester) async {
    useScreen(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(reduceMotion: true);
    processor.gate = Completer<void>();
    await open(tester);
    expect(find.text('Lendo 2 fotos'), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
    processor.gate!.complete();
    await tester.pumpAndSettle();
  });

  for (final brightness in Brightness.values) {
    testWidgets('320 pontos e fonte em 200%, tema ${brightness.name}', (
      tester,
    ) async {
      useScreen(
        tester,
        size: const Size(320, 568),
        textScale: 2,
        brightness: brightness,
      );
      processor.gate = Completer<void>();
      rejectAll();
      await open(tester, brightness: brightness, settle: false);
      expect(tester.takeException(), isNull);
      processor.gate!.complete();
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Outras dos arquivos'), 200);
      expect(tester.takeException(), isNull);
    });

    testWidgets('folha de origem, tema ${brightness.name}', (tester) async {
      useScreen(
        tester,
        size: const Size(320, 568),
        textScale: 2,
        brightness: brightness,
      );
      final chosen = <PhotoSource?>[];
      await pumpRoute<void>(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async =>
                  chosen.add(await showPhotoSourceSheet(context)),
              child: const Text('origem'),
            ),
          ),
        ),
        brightness: brightness,
      );
      for (final label in ['Da galeria', 'Dos arquivos', 'Cancelar']) {
        await tester.tap(find.text('origem'));
        await tester.pumpAndSettle();
        expect(find.text('De onde vêm as fotos?'), findsOneWidget);
        await tester.ensureVisible(find.text(label));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }
      expect(chosen, [PhotoSource.gallery, PhotoSource.files, null]);
      expect(tester.takeException(), isNull);
    });
  }
}
