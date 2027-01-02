import 'dart:async';

import 'package:app/features/doc_scanner/domain/scan_export.dart';
import 'package:app/features/doc_scanner/presentation/review/review_screen.dart';
import 'package:app/features/doc_scanner/presentation/review/scanner_widgets.dart';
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
    expect(find.text('1 · Cores vivas'), findsOneWidget);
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
    expect(
      tester.getTopLeft(find.text('Da galeria')).dy,
      tester.getTopLeft(find.text('Dos arquivos')).dy,
    );
    await tapText(tester, 'Da galeria');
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

    await tapText(tester, '1 · Cores vivas');
    expect(find.text('Página 1 de 1'), findsOneWidget);
    await tapText(tester, 'Excluir');

    expect(find.text('Nenhuma página'), findsOneWidget);
    await tapText(tester, 'Desfazer');
    expect(find.text('1 página'), findsOneWidget);
  });

  testWidgets('filtro para uma página, depois para todas', (tester) async {
    final fakes = ReviewFakes();
    await pumpReview(tester, fakes.screen());
    await tapText(tester, '1 · Cores vivas');

    await tapText(tester, 'Preto e branco');
    await goBack(tester);
    expect(find.text('1 · Preto e branco'), findsOneWidget);
    expect(find.text('2 · Cores vivas'), findsOneWidget);

    await tapText(tester, '1 · Preto e branco');
    await tapText(tester, 'Todas as 3 páginas');
    expect(find.text('Preto e branco vale para as 3 páginas.'), findsOneWidget);
    await goBack(tester);
    expect(find.text('3 · Preto e branco'), findsOneWidget);
  });

  testWidgets('a página oferece os cinco filtros na ordem, três por linha', (
    tester,
  ) async {
    useScreen(tester, size: const Size(390, 844));
    final fakes = ReviewFakes(pages: 1);
    await pumpReview(tester, fakes.screen());
    await tapText(tester, '1 · Cores vivas');

    final places = [
      for (final name in [
        'Original',
        'Cores vivas',
        'Clarear',
        'Tons de cinza',
        'Preto e branco',
      ])
        // O nome do filtro atual aparece também embaixo da prévia.
        tester.getCenter(find.text(name).last),
    ];
    expect(places[0].dy, places[2].dy);
    expect(places[0].dx, lessThan(places[1].dx));
    expect(places[1].dx, lessThan(places[2].dx));
    expect(places[3].dy, greaterThan(places[0].dy));
    expect(places[3].dx, lessThan(places[4].dx));

    await tapText(tester, 'Clarear');
    await goBack(tester);
    expect(find.text('1 · Clarear'), findsOneWidget);
  });

  testWidgets('com fonte grande, os filtros ficam em duas colunas', (
    tester,
  ) async {
    useScreen(tester, size: const Size(320, 568), textScale: 2);
    final fakes = ReviewFakes(pages: 1);
    await pumpReview(tester, fakes.screen());
    await tapText(tester, '1 · Cores vivas');

    // Pelo alto do nome: um que quebra em duas linhas tem outro centro.
    Offset at(String name) => tester.getRect(find.text(name).last).topCenter;
    expect(at('Original').dy, at('Cores vivas').dy);
    expect(at('Original').dx, lessThan(at('Cores vivas').dx));
    expect(at('Clarear').dy, greaterThan(at('Original').dy));
    expect(at('Clarear').dx, at('Original').dx);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a prévia sem memória avisa e permite tentar de novo', (
    tester,
  ) async {
    final fakes = ReviewFakes(pages: 1);
    await pumpReview(tester, fakes.screen());
    fakes.processor.failures[paths(1).first] = const ScanOutOfMemory();

    await tapText(tester, '1 · Cores vivas');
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
    await tapText(tester, '1 · Cores vivas');
    await tapText(tester, 'Cantos');

    expect(asked, hasLength(1));
  });

  testWidgets('ações do VoiceOver reordenam e excluem', (tester) async {
    final semantics = tester.ensureSemantics();
    final fakes = ReviewFakes();
    await pumpReview(tester, fakes.screen());

    final node = tester.getSemantics(
      find.bySemanticsLabel('Página 1 de 3, Cores vivas. Toque para editar'),
    );
    expect(
      node,
      matchesSemantics(
        isButton: true,
        hasTapAction: true,
        label: 'Página 1 de 3, Cores vivas. Toque para editar',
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
      tester.getCenter(find.text('1 · Cores vivas')) - const Offset(0, 60),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await gesture.moveTo(
      tester.getCenter(find.text('3 · Cores vivas')) - const Offset(0, 60),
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
    await tapText(tester, '1 · Cores vivas');
    await expectCovered();
    await goBack(tester);
    await tapText(tester, 'Exportar');
    await expectCovered();
  });

  testWidgets('Fotografar mais fica desligado durante o pedido', (
    tester,
  ) async {
    final fakes = ReviewFakes();
    await pumpReview(
      tester,
      fakes.screen(onAddPhotos: (_, _) async => const []),
    );
    fakes.camera.gate = Completer<void>();
    VoidCallback? action(String label) => tester
        .widget<IconOutlineButton>(
          find.widgetWithText(IconOutlineButton, label),
        )
        .onPressed;
    expect(action('Fotografar mais'), isNotNull);

    await tester.tap(find.text('Fotografar mais'));
    await tester.pump();

    expect(action('Fotografar mais'), isNull);
    expect(action('Adicionar fotos'), isNull);
    fakes.camera.gate!.complete();
    await tester.pumpAndSettle();
    expect(action('Fotografar mais'), isNotNull);
  });

  testWidgets('sem câmera, os botões esperam o pedido com andamento', (
    tester,
  ) async {
    final fakes = ReviewFakes();
    fakes.camera.failure = const ScanCameraUnavailable();
    final gate = Completer<List<ScanInput>>();
    var calls = 0;
    await pumpReview(
      tester,
      fakes.screen(
        onAddPhotos: (_, _) {
          calls++;
          return gate.future;
        },
      ),
    );

    await tester.tap(find.text('Escolher na galeria'));
    await tester.pump();

    // Escolhendo, nada está sendo gravado, e um segundo pedido é ignorado.
    expect(find.text('Gravando as páginas'), findsNothing);
    await tester.tap(find.text('Escolher nos arquivos'));
    await tester.pump();
    expect(calls, 1);

    fakes.processor.gate = Completer<void>();
    gate.complete(const [ScanInput('/temporario/f.jpg')]);
    await tester.pump();
    await tester.pump();
    expect(find.text('Gravando as páginas'), findsOneWidget);
    fakes.processor.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Gravando as páginas'), findsNothing);
  });

  testWidgets('cada foto recusada mostra o motivo, até o Entendi', (
    tester,
  ) async {
    final fakes = ReviewFakes(pages: 4);
    final failures = [
      const ScanImageRejected(ScanImageProblem.tooLarge),
      const ScanImageRejected(ScanImageProblem.unsupportedFormat),
      const ScanImageRejected(ScanImageProblem.unreadable),
    ];
    for (final (i, failure) in failures.indexed) {
      fakes.processor.failures[paths(4)[i]] = failure;
    }
    await pumpReview(tester, fakes.screen());

    expect(
      find.text('3 fotos não entraram. As outras continuam aqui.'),
      findsOneWidget,
    );
    expect(find.textContaining('Foto 1 é grande demais'), findsOneWidget);
    expect(find.textContaining('Foto 2 não é JPEG'), findsOneWidget);
    expect(find.textContaining('Foto 3 não abriu'), findsOneWidget);
    expect(find.textContaining('pagina-1'), findsNothing);

    await tapText(tester, 'Entendi');
    expect(find.textContaining('Foto 1'), findsNothing);
    expect(find.text('1 página'), findsOneWidget);
  });

  testWidgets('nenhuma foto entrou: motivo e outras fotos', (tester) async {
    final fakes = ReviewFakes(pages: 1);
    fakes.processor.failures[paths(1).first] = const ScanImageRejected(
      ScanImageProblem.unreadable,
    );
    await pumpReview(
      tester,
      fakes.screen(onAddPhotos: (_, _) async => const []),
    );

    expect(find.text('Nenhuma foto entrou'), findsOneWidget);
    expect(find.textContaining('Foto 1 não abriu'), findsOneWidget);
    expect(find.text('Outras da galeria'), findsOneWidget);
    expect(find.text('Entendi'), findsNothing);
  });

  testWidgets('excluir a única aceita não diz que nenhuma entrou', (
    tester,
  ) async {
    final fakes = ReviewFakes();
    for (final path in paths(3).skip(1)) {
      fakes.processor.failures[path] = const ScanImageRejected(
        ScanImageProblem.unreadable,
      );
    }
    await pumpReview(
      tester,
      fakes.screen(onAddPhotos: (_, _) async => const []),
    );

    await tapText(tester, '1 · Cores vivas');
    await tapText(tester, 'Excluir');

    expect(find.text('Página 1 excluída. Dá para desfazer.'), findsOneWidget);
    expect(find.text('Nenhuma página'), findsOneWidget);
    expect(find.text('Nenhuma foto entrou'), findsNothing);
    expect(find.textContaining('Nenhuma das'), findsNothing);
    expect(find.textContaining('Foto 2'), findsNothing);
    expect(find.text('Outras da galeria'), findsNothing);
    expect(find.text('Fotos da galeria'), findsOneWidget);
  });

  testWidgets('a folha não encontrada tem a etiqueta Ajustar', (tester) async {
    final fakes = ReviewFakes();
    await pumpReview(
      tester,
      fakes.screen(
        startWithCamera: false,
        initialPhotos: const [ScanInput('/temporario/f.jpg')],
      ),
    );

    expect(find.text('Ajustar'), findsOneWidget);
  });

  testWidgets('ao arrastar, as outras abrem espaço antes de soltar', (
    tester,
  ) async {
    final fakes = ReviewFakes();
    await pumpReview(tester, fakes.screen());
    Offset at(String caption) => tester.getCenter(find.text(caption));
    final places = [
      at('1 · Cores vivas'),
      at('2 · Cores vivas'),
      at('3 · Cores vivas'),
    ];

    final gesture = await tester.startGesture(places[0] - const Offset(0, 60));
    await tester.pump(const Duration(milliseconds: 500));
    await gesture.moveTo(places[2] - const Offset(0, 60));
    await tester.pump();

    // Os números só se refazem ao soltar.
    expect(at('2 · Cores vivas'), places[0]);
    expect(at('3 · Cores vivas'), places[1]);
    expect(at('1 · Cores vivas'), places[2]);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(at('1 · Cores vivas'), places[0]);
  });

  for (final reduce in [false, true]) {
    testWidgets('girar anima, menos com Reduzir Movimento: $reduce', (
      tester,
    ) async {
      final fakes = ReviewFakes(pages: 1);
      await pumpReview(tester, fakes.screen());
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(reduceMotion: reduce);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tapText(tester, '1 · Cores vivas');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Girar'));
      await tester.pump();

      expect(tester.hasRunningAnimations && !reduce, !reduce);
      final turning = tester
          .widgetList<Transform>(
            find.descendant(
              of: find.byType(PagePreview).first,
              matching: find.byType(Transform),
            ),
          )
          .first;
      expect(turning.transform.getRotation().entry(0, 1) == 0, reduce);
      await tester.pumpAndSettle();
    });
  }

  testWidgets('PDF e JPEG ficam lado a lado a partir de 390 pontos', (
    tester,
  ) async {
    for (final (width, side) in [(390.0, true), (375.0, false)]) {
      useScreen(tester, size: Size(width, 844));
      final fakes = ReviewFakes();
      await pumpReview(tester, fakes.screen());
      await tapText(tester, 'Exportar');

      expect(
        tester.getTopLeft(find.text('PDF')).dy ==
            tester.getTopLeft(find.text('JPEG')).dy,
        side,
        reason: '$width',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('em paisagem com fonte 200%, Cancelar continua à vista', (
    tester,
  ) async {
    useScreen(tester, size: const Size(667, 375), textScale: 2);
    final fakes = ReviewFakes();
    fakes.exporter.gate = Completer<void>();
    await pumpReview(tester, fakes.screen());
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
    await tester.ensureVisible(find.text('Criar PDF'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Criar PDF'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(tester.takeException(), isNull);
    expect(find.text('Cancelar').hitTestable(), findsOneWidget);
    expect(
      find.text('Preparando as páginas: 0 de 3').hitTestable(),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancelar'));
    fakes.exporter.gate!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('Anterior e Próxima com o filtro no alto em fonte 200%', (
    tester,
  ) async {
    useScreen(tester, size: const Size(320, 568), textScale: 2);
    final fakes = ReviewFakes();
    await pumpReview(tester, fakes.screen());
    await tapText(tester, '1 · Cores vivas');
    await tapText(tester, 'Próxima');

    final previous = tester.getRect(find.text('Anterior'));
    final next = tester.getRect(find.text('Próxima'));
    final name = tester.getRect(find.text('Cores vivas').first);
    expect(previous.center.dy, next.center.dy);
    expect(name.bottom, lessThanOrEqualTo(previous.top));
    expect(previous.right, lessThanOrEqualTo(next.left));
    expect(tester.takeException(), isNull);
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

      await tapText(tester, '1 · Cores vivas');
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

  testWidgets('entrando pelas fotos, pede as fotos sem a origem', (
    tester,
  ) async {
    final fakes = ReviewFakes();
    final origins = <ScanPhotoOrigin?>[];

    await pumpReview(
      tester,
      fakes.screen(
        startWithCamera: false,
        startWithPhotos: true,
        onAddPhotos: (_, origin) async {
          origins.add(origin);
          return const [ScanInput('/temporario/f.jpg')];
        },
      ),
    );

    expect(origins, [null]);
    expect(find.text('1 página'), findsOneWidget);
  });

  testWidgets('desistir das fotos ao entrar sai da tela', (tester) async {
    final fakes = ReviewFakes();

    await pumpReview(
      tester,
      fakes.screen(
        startWithCamera: false,
        startWithPhotos: true,
        onAddPhotos: (_, _) async => const [],
      ),
    );

    expect(find.byType(ScannerReviewScreen), findsNothing);
    expect(find.text('menu'), findsOneWidget);
  });
}
