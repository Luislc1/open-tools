import 'dart:async';

import 'package:app/features/doc_scanner/domain/scan_export.dart';
import 'package:app/shared/widgets/privacy_cover.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../support/pump_app.dart';
import 'review_support.dart';

void main() {
  setUpAll(loadAppFont);

  final menu = find.text('menu');

  testWidgets('o atalho Câmera abre a câmera e mostra as páginas', (
    tester,
  ) async {
    final fakes = ReviewFakes();
    await pumpReview(tester, fakes.screen());

    expect(find.text('3 páginas'), findsOneWidget);
    expect(find.text('1 · Realçar'), findsOneWidget);
    expect(find.text('Adicionar fotos'), findsNothing);
  });

  testWidgets('mostra andamento enquanto as páginas são gravadas', (
    tester,
  ) async {
    final fakes = ReviewFakes();
    fakes.camera.gate = Completer<void>();
    await pumpThemedScreen(tester, fakes.screen());

    expect(find.text('Gravando as páginas'), findsOneWidget);
    fakes.camera.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('3 páginas'), findsOneWidget);
  });

  testWidgets('desistir da primeira captura volta ao menu', (tester) async {
    final fakes = ReviewFakes(pages: 0);
    await pumpReview(tester, fakes.screen());

    expect(menu, findsOneWidget);
  });

  testWidgets('câmera indisponível avisa e voltar sai', (tester) async {
    final fakes = ReviewFakes();
    fakes.camera.failure = const ScanCameraUnavailable();
    await pumpReview(tester, fakes.screen());

    expect(find.text('A câmera não está disponível'), findsOneWidget);
    await goBack(tester);
    expect(menu, findsOneWidget);
  });

  testWidgets('permissão negada oferece os Ajustes e as fotos', (tester) async {
    final fakes = ReviewFakes();
    fakes.camera.failure = const ScanPermissionDenied();
    var opened = 0;
    await pumpReview(
      tester,
      fakes.screen(
        onOpenSettings: () => opened++,
        onAddPhotos: (_, _) async => const [ScanInput('/temporario/f.jpg')],
      ),
    );

    expect(find.text('O Open Tool não tem acesso à câmera'), findsOneWidget);
    await tapText(tester, 'Abrir os Ajustes');
    expect(opened, 1);
    await tapText(tester, 'Escolher na galeria');
    expect(find.text('1 página'), findsOneWidget);
  });

  testWidgets('falha ao fotografar mais volta à revisão sem perder nada', (
    tester,
  ) async {
    final fakes = ReviewFakes();
    await pumpReview(tester, fakes.screen());
    fakes.camera.failure = const ScanCameraUnavailable();

    await tapText(tester, 'Fotografar mais');
    expect(
      find.text('As 3 páginas continuam na revisão. Voltar leva até elas.'),
      findsOneWidget,
    );
    await goBack(tester);

    expect(find.text('3 páginas'), findsOneWidget);
  });

  testWidgets('sair sem exportar pede confirmação', (tester) async {
    final fakes = ReviewFakes();
    await pumpReview(tester, fakes.screen());

    await goBack(tester);
    expect(find.text('Sair sem exportar?'), findsOneWidget);
    await tapText(tester, 'Continuar revisando');
    expect(find.text('3 páginas'), findsOneWidget);

    await goBack(tester);
    await tapText(tester, 'Descartar e sair');
    expect(menu, findsOneWidget);
    expect(fakes.processor.discarded, paths(3));
  });

  testWidgets('excluir na página volta à grade, com Desfazer', (tester) async {
    final fakes = ReviewFakes(pages: 1);
    await pumpReview(tester, fakes.screen());

    await tapText(tester, '1 · Realçar');
    expect(find.text('Página 1 de 1'), findsOneWidget);
    await tapText(tester, 'Excluir');

    expect(find.text('Nenhuma página'), findsOneWidget);
    await tapText(tester, 'Desfazer');
    expect(find.text('1 página'), findsOneWidget);
  });

  testWidgets('filtro para uma página, depois para todas', (tester) async {
    final fakes = ReviewFakes();
    await pumpReview(tester, fakes.screen());
    await tapText(tester, '1 · Realçar');

    await tapText(tester, 'Preto e branco');
    await goBack(tester);
    expect(find.text('1 · Preto e branco'), findsOneWidget);
    expect(find.text('2 · Realçar'), findsOneWidget);

    await tapText(tester, '1 · Preto e branco');
    await tapText(tester, 'Todas as 3 páginas');
    expect(find.text('Preto e branco vale para as 3 páginas.'), findsOneWidget);
    await goBack(tester);
    expect(find.text('3 · Preto e branco'), findsOneWidget);
  });

  testWidgets('a prévia sem memória avisa e permite tentar de novo', (
    tester,
  ) async {
    final fakes = ReviewFakes(pages: 1);
    await pumpReview(tester, fakes.screen());
    fakes.processor.failures[paths(1).first] = const ScanOutOfMemory();

    await tapText(tester, '1 · Realçar');
    expect(find.textContaining('não coube na memória'), findsOneWidget);
    fakes.processor.failures.clear();
    await tapText(tester, 'Tentar de novo');
    expect(find.textContaining('não coube na memória'), findsNothing);
  });

  testWidgets('Cantos usa a página ajustada', (tester) async {
    final fakes = ReviewFakes(pages: 1);
    final asked = <int>[];
    await pumpReview(
      tester,
      fakes.screen(
        onAdjustCorners: (_, page) async {
          asked.add(page.id);
          return page.copyWith(corners: page.corners);
        },
      ),
    );
    await tapText(tester, '1 · Realçar');
    await tapText(tester, 'Cantos');

    expect(asked, hasLength(1));
  });

  testWidgets('ações do VoiceOver reordenam e excluem', (tester) async {
    final semantics = tester.ensureSemantics();
    final fakes = ReviewFakes();
    await pumpReview(tester, fakes.screen());

    final node = tester.getSemantics(
      find.bySemanticsLabel('Página 1 de 3, Realçar. Toque para editar'),
    );
    expect(
      node,
      matchesSemantics(
        isButton: true,
        hasTapAction: true,
        label: 'Página 1 de 3, Realçar. Toque para editar',
        customActions: const [
          CustomSemanticsAction(label: 'Mover para depois'),
          CustomSemanticsAction(label: 'Girar'),
          CustomSemanticsAction(label: 'Excluir'),
        ],
      ),
    );
    semantics.dispose();
  });

  testWidgets('segurar e arrastar muda a ordem', (tester) async {
    final fakes = ReviewFakes();
    await pumpReview(tester, fakes.screen());
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('1 · Realçar')) - const Offset(0, 60),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await gesture.moveTo(
      tester.getCenter(find.text('3 · Realçar')) - const Offset(0, 60),
    );
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    await tapText(tester, 'Exportar');
    await tapText(tester, 'Criar PDF');
    expect(fakes.exporter.requests.single.pages.map((page) => page.path), [
      paths(3)[1],
      paths(3)[2],
      paths(3)[0],
    ]);
  });

  testWidgets('exporta, compartilha e sai sem perguntar', (tester) async {
    final fakes = ReviewFakes();
    await pumpReview(tester, fakes.screen());
    await tapText(tester, 'Exportar');

    await tapText(tester, 'Criar PDF');
    expect(find.text('PDF pronto'), findsOneWidget);
    expect(find.text('3 páginas · 1,2 MB'), findsOneWidget);

    await tapText(tester, 'Salvar ou compartilhar');
    await tester.pump(const Duration(seconds: 2));
    expect(fakes.sharer.shared.single.name, 'documento-30-12-2026.pdf');

    await goBack(tester);
    expect(find.text('Criar PDF'), findsOneWidget);
    await goBack(tester);
    await goBack(tester);
    expect(menu, findsOneWidget);
    expect(fakes.processor.discarded, paths(3));
  });

  testWidgets('andamento só depois de 300 ms, e dá para cancelar', (
    tester,
  ) async {
    final fakes = ReviewFakes();
    fakes.exporter.gate = Completer<void>();
    await pumpReview(tester, fakes.screen());
    await tapText(tester, 'Exportar');

    await tester.tap(find.text('Criar PDF'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Cancelar'), findsNothing);
    await tester.tap(find.text('Criar PDF'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Preparando as páginas: 0 de 3'), findsOneWidget);
    expect(fakes.exporter.requests, hasLength(1));

    await tester.tap(find.text('Cancelar'));
    fakes.exporter.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Criar PDF'), findsOneWidget);
    expect(fakes.exporter.files, isEmpty);
  });

  for (final (failure, message) in <(ScanFailure, String)>[
    (const ScanOutOfSpace(), 'falta espaço no aparelho'),
    (const ScanOutOfMemory(), 'ficou sem memória'),
    (const ScanOperationFailed(), 'Não deu para concluir'),
    (
      const ScanImageRejected(ScanImageProblem.unreadable, pageNumber: 2),
      'A página 2 não abriu',
    ),
  ]) {
    testWidgets('falha na exportação: $message', (tester) async {
      final fakes = ReviewFakes();
      fakes.exporter.failure = failure;
      await pumpReview(tester, fakes.screen());
      await tapText(tester, 'Exportar');

      await tapText(tester, 'Criar PDF');

      expect(find.textContaining(message), findsOneWidget);
      expect(
        find.text(
          failure is ScanImageRejected ? 'Voltar às páginas' : 'Tentar de novo',
        ),
        findsOneWidget,
      );
    });
  }

  testWidgets('a capa cobre a revisão, a página e a exportação', (
    tester,
  ) async {
    final fakes = ReviewFakes();
    await pumpReview(tester, fakes.screen());
    Future<void> expectCovered() async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(find.byKey(PrivacyCover.coverKey), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
    }

    await expectCovered();
    await tapText(tester, '1 · Realçar');
    await expectCovered();
    await goBack(tester);
    await tapText(tester, 'Exportar');
    await expectCovered();
  });

  for (final brightness in Brightness.values) {
    testWidgets('cabe em 320 pontos com fonte 200% (${brightness.name})', (
      tester,
    ) async {
      useScreen(
        tester,
        size: const Size(320, 568),
        textScale: 2,
        brightness: brightness,
      );
      final fakes = ReviewFakes();
      await pumpReview(
        tester,
        fakes.screen(
          onAddPhotos: (_, _) async => const [],
          onAdjustCorners: (_, _) async => null,
        ),
        brightness: brightness,
      );
      expect(tester.takeException(), isNull);

      await tapText(tester, '1 · Realçar');
      await tapText(tester, 'Todas as 3 páginas');
      expect(tester.takeException(), isNull);
      await goBack(tester);

      await tester.scrollUntilVisible(
        find.text('Exportar'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tapText(tester, 'Exportar');
      await tester.scrollUntilVisible(
        find.text('Criar PDF'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tapText(tester, 'JPEG');
      await tester.scrollUntilVisible(
        find.text('Criar 3 imagens JPEG'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tapText(tester, 'Criar 3 imagens JPEG');
      expect(find.text('3 imagens prontas'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('avisos de câmera cabem em 320 pontos (${brightness.name})', (
      tester,
    ) async {
      useScreen(
        tester,
        size: const Size(320, 568),
        textScale: 2,
        brightness: brightness,
      );
      final fakes = ReviewFakes();
      fakes.camera.failure = const ScanPermissionDenied();
      await pumpReview(
        tester,
        fakes.screen(
          onOpenSettings: () {},
          onAddPhotos: (_, _) async => const [],
        ),
        brightness: brightness,
      );

      expect(tester.takeException(), isNull);
    });
  }
}
