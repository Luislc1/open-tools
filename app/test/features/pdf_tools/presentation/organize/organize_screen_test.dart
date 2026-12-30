import 'dart:async';

import 'package:app/core/result.dart';
import 'package:app/core/sharing/file_sharer.dart';
import 'package:app/features/pdf_tools/domain/pdf_writer.dart';
import 'package:app/features/pdf_tools/presentation/organize/organize_messages.dart';
import 'package:app/shared/theme/tokens.dart';
import 'package:app/shared/widgets/line_icon.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../support/contrast.dart';
import '../../../../support/pump_app.dart';
import '../../support/fakes.dart';
import 'organize_support.dart';

void main() {
  setUpAll(loadAppFont);

  late OrganizeFakes fakes;
  setUp(() => fakes = OrganizeFakes());

  /// O que o VoiceOver ouviu.
  List<String> listenAnnouncements(WidgetTester tester) {
    final heard = <String>[];
    tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(
      SystemChannels.accessibility,
      (message) async {
        final map = message! as Map<Object?, Object?>;
        if (map['type'] == 'announce') {
          heard.add((map['data']! as Map)['message'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<Object?>(
            SystemChannels.accessibility,
            null,
          ),
    );
    return heard;
  }

  final scrollable = find.byType(Scrollable).first;

  double offset(WidgetTester tester) =>
      tester.state<ScrollableState>(scrollable).position.pixels;

  void scrollTo(WidgetTester tester, double pixels) =>
      tester.state<ScrollableState>(scrollable).position.jumpTo(pixels);

  void scrollToEnd(WidgetTester tester) => scrollTo(
    tester,
    tester.state<ScrollableState>(scrollable).position.maxScrollExtent,
  );

  Future<void> tap(
    WidgetTester tester,
    Finder finder, {
    bool settle = true,
  }) async {
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(finder, 150, scrollable: scrollable);
    }
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    if (settle) await tester.pumpAndSettle();
  }

  /// O número embaixo da miniatura; o toque é nela.
  Finder pageLabel(int number) => find.descendant(
    of: find.byType(SliverGrid),
    matching: find.textContaining(RegExp('^$number(,|\$)')),
  );

  Future<void> select(WidgetTester tester, int number) async {
    final label = pageLabel(number);
    if (label.evaluate().isEmpty) {
      await tester.scrollUntilVisible(label, 150, scrollable: scrollable);
    }
    await Scrollable.ensureVisible(tester.element(label), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(label) - const Offset(0, 60));
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester) async {
    await pumpOrganize(tester, fakes);
    await tap(tester, find.text('Escolher PDF'));
  }

  SemanticsNode pageNode(WidgetTester tester, int number) =>
      tester.getSemantics(find.bySemanticsLabel(RegExp('^Página $number,')));

  Future<void> custom(WidgetTester tester, int number, String action) async {
    final node = pageNode(tester, number);
    tester.binding.performSemanticsAction(
      SemanticsActionEvent(
        type: SemanticsAction.customAction,
        viewId: tester.view.viewId,
        nodeId: node.id,
        arguments: CustomSemanticsAction.getIdentifier(
          CustomSemanticsAction(label: action),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Os números na ordem da grade.
  List<int> order(WidgetTester tester) {
    final found = <(Offset, int)>[];
    for (final element
        in find
            .descendant(
              of: find.byType(SliverGrid),
              matching: find.byType(Text),
            )
            .evaluate()) {
      final data = (element.widget as Text).data!;
      final box = element.renderObject! as RenderBox;
      found.add((
        box.localToGlobal(Offset.zero),
        int.parse(data.split(',').first),
      ));
    }
    found.sort((a, b) {
      final row = a.$1.dy.round().compareTo(b.$1.dy.round());
      return row != 0 ? row : a.$1.dx.compareTo(b.$1.dx);
    });
    return [for (final (_, number) in found) number];
  }

  testWidgets('escolhe, mexe, gera e compartilha', (tester) async {
    useScreen(tester);
    final heard = listenAnnouncements(tester);
    await pumpOrganize(tester, fakes);
    expect(find.text('Escolha um PDF'), findsOneWidget);

    await tap(tester, find.text('Escolher PDF'));
    expect(find.text('8 páginas · 0,1\u00a0MB'), findsOneWidget);
    expect(find.text('Gerar PDF'), findsOneWidget);
    expect(find.text('Antes de gerar'), findsNothing);
    expect(heard, ['${isolated('apostila-pao.pdf')}, 8 páginas']);

    await select(tester, 2);
    expect(find.text('1 escolhida'), findsOneWidget);
    expect(find.text('Gerar PDF'), findsNothing);
    await tap(tester, find.bySemanticsLabel('Girar à direita'));
    expect(find.text('2, girada'), findsOneWidget);
    expect(heard.last, 'Página girada à direita');
    await tap(tester, find.bySemanticsLabel('Girar à esquerda'));
    await tap(tester, find.bySemanticsLabel('Girar à esquerda'));
    expect(heard.last, 'Página girada à esquerda');

    await tap(tester, find.bySemanticsLabel('Mover para depois'));
    expect(order(tester).take(3), [1, 3, 2]);
    expect(heard.last, 'Página 2 na posição 3 de 8');
    await tap(tester, find.bySemanticsLabel('Mover para antes'));
    expect(order(tester).take(3), [1, 2, 3]);

    await tap(tester, find.text('Excluir'));
    expect(find.text('7 páginas'), findsOneWidget);
    expect(heard.last, '1 página excluída. Dá para desfazer.');
    await tap(tester, find.text('Desfazer'));
    expect(find.text('8 páginas'), findsOneWidget);
    expect(heard.last, 'Desfeito');
    await select(tester, 2);
    await tap(tester, find.text('Excluir'));

    await tap(tester, find.text('Gerar PDF'));
    expect(find.text('PDF pronto'), findsOneWidget);
    expect(find.text('7 páginas · 0,1\u00a0MB'), findsOneWidget);
    expect(find.text('Nome do arquivo'), findsOneWidget);
    expect(heard.last, 'PDF pronto');
    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    expect(find.text('Escreva um nome para o arquivo.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'ata');
    await tester.pump();
    await tester.tap(find.text('Salvar ou compartilhar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Pronto'), findsOneWidget);
    expect(fakes.sharer.shared.single.name, 'ata.pdf');
    await tester.pumpAndSettle(const Duration(seconds: 2));
  });

  testWidgets('cada página diz número, rotação, posição e escolha', (
    tester,
  ) async {
    useScreen(tester);
    final handle = tester.ensureSemantics();
    final heard = listenAnnouncements(tester);
    await choose(tester);

    await custom(tester, 3, 'Girar à esquerda');
    expect(
      pageNode(tester, 3),
      isSemantics(
        label: 'Página 3, girada 270 graus, posição 3 de 8',
        isButton: true,
        hasSelectedState: true,
        isSelected: false,
        hasTapAction: true,
      ),
    );
    await custom(tester, 3, 'Mover para antes');
    expect(order(tester).take(3), [1, 3, 2]);
    expect(heard.last, 'Página 3 na posição 2 de 8');
    await custom(tester, 3, 'Mover para depois');
    await custom(tester, 3, 'Girar à direita');
    await custom(tester, 3, 'Excluir');
    expect(order(tester), [1, 2, 4, 5, 6, 7, 8]);

    await select(tester, 1);
    expect(pageNode(tester, 1), isSemantics(isSelected: true));
    handle.dispose();
  });

  testWidgets('arrastar muda a ordem, num passo só', (tester) async {
    useScreen(tester);
    await choose(tester);
    final from = tester.getCenter(pageLabel(1)) - const Offset(0, 60);
    final to = tester.getCenter(pageLabel(3)) - const Offset(0, 60);
    final drag = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 450));
    await drag.moveTo(to);
    await tester.pump();
    await drag.up();
    await tester.pumpAndSettle();

    expect(order(tester).take(3), [2, 3, 1]);
    await tap(tester, find.text('Desfazer'));
    expect(order(tester).take(3), [1, 2, 3]);
  });

  testWidgets('arrastar até a borda rola a grade', (tester) async {
    useScreen(tester);
    fakes.reader.pageCount = 60;
    await choose(tester);
    final drag = await tester.startGesture(
      tester.getCenter(pageLabel(1)) - const Offset(0, 60),
    );
    await tester.pump(const Duration(milliseconds: 450));
    final area = tester.getRect(find.byType(CustomScrollView));
    await drag.moveTo(Offset(area.center.dx, area.bottom - 5));
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(offset(tester), greaterThan(300));
    await drag.up();
    await tester.pumpAndSettle();
    final stopped = offset(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(offset(tester), stopped);
  });

  testWidgets('todas escolhidas desliga Excluir e diz o motivo', (
    tester,
  ) async {
    useScreen(tester);
    final handle = tester.ensureSemantics();
    final heard = listenAnnouncements(tester);
    fakes.reader.pageCount = 2;
    await choose(tester);
    await select(tester, 1);
    await select(tester, 2);

    const reason = 'Não dá para excluir todas. Deixe pelo menos uma página.';
    expect(find.text(reason), findsOneWidget);
    expect(heard.where((message) => message == reason), hasLength(1));
    expect(
      tester.getSemantics(find.bySemanticsLabel('Excluir')),
      isSemantics(hasEnabledState: true, isEnabled: false),
    );
    handle.dispose();
  });

  testWidgets('escolhidas separadas não andam, e a tela explica', (
    tester,
  ) async {
    useScreen(tester);
    final handle = tester.ensureSemantics();
    await choose(tester);
    await select(tester, 1);
    await select(tester, 3);
    expect(
      find.text('Para mover, escolha uma página ou páginas vizinhas.'),
      findsOneWidget,
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Mover para depois')),
      isSemantics(isEnabled: false),
    );
    handle.dispose();
  });

  testWidgets('com a faixa fora da vista, Extrair pede dois toques', (
    tester,
  ) async {
    useScreen(tester);
    final heard = listenAnnouncements(tester);
    fakes.reader
      ..pageCount = 40
      ..features = {PdfFeature.bookmarks};
    await choose(tester);
    await select(tester, 30);
    expect(offset(tester), greaterThan(300));

    await tap(tester, find.text('Extrair'));
    expect(fakes.writer.organized, isEmpty);
    expect(find.text('Antes de gerar').hitTestable(), findsOneWidget);
    expect(heard.last, startsWith('Antes de extrair. Marcadores'));

    // Mudar a escolha volta a pedir os dois toques.
    await select(tester, 31);
    await tap(tester, find.text('Extrair'));
    expect(fakes.writer.organized, isEmpty);
    scrollToEnd(tester);
    await tester.pumpAndSettle();
    await tap(tester, find.text('Extrair'));
    expect(fakes.writer.organized, hasLength(1));
    expect(
      find.text('2 páginas, extraídas de ${isolated('apostila-pao.pdf')}'),
      findsOneWidget,
    );
  });

  testWidgets('com a faixa à vista, um toque basta', (tester) async {
    useScreen(tester);
    fakes.reader.features = {PdfFeature.bookmarks};
    await choose(tester);
    await tester.tapAt(tester.getCenter(pageLabel(1)) - const Offset(0, 60));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Extrair'));
    expect(fakes.writer.organized, hasLength(1));
  });

  testWidgets('milhares de páginas: só as à vista são montadas e pedidas', (
    tester,
  ) async {
    useScreen(tester);
    fakes.reader.pageCount = 5000;
    await choose(tester);
    expect(find.byType(Image).evaluate().length, lessThan(30));
    expect(fakes.reader.requested.length, lessThan(30));
    scrollToEnd(tester);
    await tester.pumpAndSettle();
    expect(pageLabel(5000), findsOneWidget);
    expect(fakes.reader.requested.length, lessThan(60));
    expect(find.text('Gerar PDF').hitTestable(), findsOneWidget);
  });

  testWidgets('a miniatura tem pelo menos 96 por 72, em duas colunas em 320', (
    tester,
  ) async {
    useScreen(tester, size: const Size(320, 568));
    await choose(tester);
    scrollTo(tester, 200);
    await tester.pumpAndSettle();
    final target = tester.getSize(find.byType(LongPressDraggable<int>).first);
    expect(target.width, greaterThanOrEqualTo(96));
    expect(target.height, greaterThanOrEqualTo(72));
    final one = tester.getTopLeft(pageLabel(1));
    expect(tester.getTopLeft(pageLabel(2)).dy, one.dy);
    expect(tester.getTopLeft(pageLabel(3)).dy, greaterThan(one.dy));
  });

  testWidgets('andamento só depois de 300 ms, com cancelar fixo', (
    tester,
  ) async {
    useScreen(tester, size: const Size(320, 568), textScale: 2);
    final heard = listenAnnouncements(tester);
    await choose(tester);
    fakes.writer.gate = Completer<void>();
    await tap(tester, find.text('Gerar PDF'), settle: false);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Cancelar'), findsNothing);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pumpAndSettle();
    expect(find.text('Cancelar').hitTestable(), findsOneWidget);
    expect(heard.last, 'Gerando o PDF: 0 de 1');
    expect(
      find.text(
        'Se cancelar, nada é salvo. O original não muda.',
        skipOffstage: false,
      ),
      findsOneWidget,
    );

    await tap(tester, find.text('Cancelar'), settle: false);
    fakes.writer.gate!.complete();
    await tester.pumpAndSettle();
    expect(heard.last, 'Cancelado. Nada foi salvo.');
    expect(find.text('Gerar PDF'), findsOneWidget);
  });

  testWidgets('com fonte 200% em 320, as ações ficam fixas', (tester) async {
    useScreen(tester, size: const Size(320, 568), textScale: 2);
    fakes.reader.pageCount = 40;
    await choose(tester);
    await select(tester, 1);
    scrollToEnd(tester);
    await tester.pumpAndSettle();
    for (final text in ['Antes', 'Depois', 'Excluir', 'Extrair']) {
      expect(find.text(text).hitTestable(), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('a falha ao gerar aparece com a tela rolada, dita uma vez', (
    tester,
  ) async {
    useScreen(tester);
    final heard = listenAnnouncements(tester);
    fakes.reader.pageCount = 40;
    await choose(tester);
    scrollToEnd(tester);
    await tester.pumpAndSettle();
    fakes.writer.failure = const PdfOutOfSpace();
    await tap(tester, find.text('Gerar PDF'));

    const message =
        'Não deu para criar o PDF porque falta espaço no aparelho. '
        'Libere uns 30 MB e tente de novo.';
    expect(find.text(message).hitTestable(), findsOneWidget);
    expect(heard.where((said) => said == message), hasLength(1));
    fakes.writer.failure = null;
    await tap(tester, find.text('Tentar de novo'));
    expect(find.text('PDF pronto'), findsOneWidget);
  });

  for (final reduceMotion in [false, true]) {
    testWidgets('volta ao topo, Reduzir Movimento $reduceMotion', (
      tester,
    ) async {
      useScreen(tester);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(reduceMotion: reduceMotion);
      fakes.reader.pageCount = 40;
      await choose(tester);
      scrollToEnd(tester);
      await tester.pumpAndSettle();
      fakes.writer.failure = const PdfOutOfMemory();
      await tester.tap(find.text('Gerar PDF'));
      await tester.pump();
      await tester.pump();

      expect(offset(tester), reduceMotion ? 0 : greaterThan(0));
      await tester.pumpAndSettle();
      expect(offset(tester), 0);
    });
  }

  testWidgets('um recusado é dito uma vez, e o atual fica', (tester) async {
    useScreen(tester);
    final heard = listenAnnouncements(tester);
    await choose(tester);
    heard.clear();
    fakes.picker.picked = [fakeFile('b.pdf')];
    fakes.reader.failures['b.pdf'] = const PdfCorrupted();
    await tap(tester, find.text('Trocar'));
    expect(heard, [
      'O arquivo não entrou. O anterior continua aqui. '
          '${isolated('b.pdf')} está danificado e não abre.',
    ]);
    expect(find.text('apostila-pao.pdf'), findsOneWidget);
  });

  testWidgets('a falha de compartilhamento aparece e é dita', (tester) async {
    useScreen(tester);
    final heard = listenAnnouncements(tester);
    await choose(tester);
    await tap(tester, find.text('Gerar PDF'));
    fakes.sharer.result = const Err(SharingUnavailable());
    await tap(tester, find.text('Salvar ou compartilhar'));
    const message = 'Não deu para abrir o compartilhamento. Tente de novo.';
    expect(find.text(message), findsOneWidget);
    expect(heard.last, message);
  });

  testWidgets('voltar do "Pronto" volta às páginas', (tester) async {
    useScreen(tester);
    await choose(tester);
    await tap(tester, find.text('Gerar PDF'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Gerar PDF'), findsOneWidget);
    expect(fakes.files.discarded, hasLength(1));
  });

  testWidgets('a cópia demorada mostra andamento e cancela', (tester) async {
    useScreen(tester);
    final heard = listenAnnouncements(tester);
    fakes.picker = _CopyingPicker();
    await pumpOrganize(tester, fakes);
    await tap(tester, find.text('Escolher PDF'), settle: false);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Cancelar'), findsNothing);
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('25%'), findsOneWidget);
    expect(heard, ['Copiando o arquivo']);
    await tester.tap(find.text('Cancelar'));
    fakes.picker.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Escolha um PDF'), findsOneWidget);
  });

  testWidgets('a leitura demorada é mostrada', (tester) async {
    useScreen(tester);
    fakes.reader.gate = Completer<void>();
    await pumpOrganize(tester, fakes);
    await tap(tester, find.text('Escolher PDF'), settle: false);
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(PrimaryButton), findsOneWidget);
    expect(
      tester.widget<PrimaryButton>(find.byType(PrimaryButton)).busy,
      isTrue,
    );
    fakes.reader.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Gerar PDF'), findsOneWidget);
  });

  testWidgets('com Reduzir Movimento, a faixa de perdas vem num salto', (
    tester,
  ) async {
    useScreen(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(reduceMotion: true);
    fakes.reader
      ..pageCount = 40
      ..features = {PdfFeature.bookmarks};
    await choose(tester);
    await select(tester, 30);
    await tester.tap(find.text('Extrair'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Antes de gerar').hitTestable(), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
  });

  /// A célula da página [number], inteira.
  Finder cell(int number) => find.byKey(ValueKey(number));

  testWidgets('o foco do VoiceOver segue a página movida', (tester) async {
    useScreen(tester);
    final handle = tester.ensureSemantics();
    await choose(tester);
    final id = pageNode(tester, 3).id;
    await custom(tester, 3, 'Mover para antes');
    expect(pageNode(tester, 3).id, id);
    await custom(tester, 3, 'Mover para depois');
    await custom(tester, 3, 'Mover para depois');
    expect(order(tester).take(4), [1, 2, 4, 3]);
    expect(pageNode(tester, 3).id, id);
    handle.dispose();
  });

  testWidgets('a página 2 oferece "Mover para antes", e a 1 não', (
    tester,
  ) async {
    useScreen(tester);
    final handle = tester.ensureSemantics();
    await choose(tester);
    List<String?> actions(int number) => [
      for (final id in pageNode(
        tester,
        number,
      ).getSemanticsData().customSemanticsActionIds!)
        CustomSemanticsAction.getAction(id)!.label,
    ];
    expect(actions(2), contains('Mover para antes'));
    expect(actions(1), isNot(contains('Mover para antes')));
    expect(actions(8), isNot(contains('Mover para depois')));
    handle.dispose();
  });

  testWidgets('a miniatura é desenhada girada, e a escolhida tem o visto', (
    tester,
  ) async {
    useScreen(tester);
    await choose(tester);
    int turns(int number) => tester
        .widget<RotatedBox>(
          find.descendant(of: cell(number), matching: find.byType(RotatedBox)),
        )
        .quarterTurns;
    Finder check(int number) => find.descendant(
      of: cell(number),
      matching: find.byWidgetPredicate(
        (w) => w is LineIcon && w.icon == LineIcons.check,
      ),
    );
    expect(check(2), findsNothing);
    await select(tester, 2);
    expect(check(2), findsOneWidget);
    expect(check(1), findsNothing);
    await tap(tester, find.bySemanticsLabel('Girar à esquerda'));
    expect((turns(1), turns(2)), (0, 3));
  });

  Future<void> expectLocked(WidgetTester tester) async {
    final node = pageNode(tester, 2);
    expect(node, isSemantics(hasEnabledState: true, isEnabled: false));
    expect(node, isSemantics(hasTapAction: false));
    expect(node.getSemanticsData().customSemanticsActionIds ?? [], isEmpty);
    final draggable = tester.widget<LongPressDraggable<int>>(
      find.descendant(
        of: cell(2),
        matching: find.byType(LongPressDraggable<int>),
      ),
    );
    expect(draggable.maxSimultaneousDrags, 0);
    final ink = tester.widget<InkWell>(
      find.descendant(of: cell(2), matching: find.byType(InkWell)),
    );
    expect(ink.onTap, isNull);
  }

  testWidgets('gerando, a grade fica travada', (tester) async {
    useScreen(tester);
    final handle = tester.ensureSemantics();
    await choose(tester);
    fakes.writer.gate = Completer<void>();
    await tap(tester, find.text('Gerar PDF'), settle: false);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    await expectLocked(tester);
    fakes.writer.gate!.complete();
    await tester.pumpAndSettle();
    handle.dispose();
  });

  testWidgets('lendo outro arquivo, a grade fica travada', (tester) async {
    useScreen(tester);
    final handle = tester.ensureSemantics();
    await choose(tester);
    fakes.reader.gate = Completer<void>();
    fakes.picker.picked = [fakeFile('b.pdf')];
    await tap(tester, find.text('Trocar'), settle: false);
    await tester.pump(const Duration(milliseconds: 350));
    await expectLocked(tester);
    fakes.reader.gate!.complete();
    await tester.pumpAndSettle();
    handle.dispose();
  });

  testWidgets('soltar a página sobre ela mesma não muda nada', (tester) async {
    useScreen(tester);
    final heard = listenAnnouncements(tester);
    await choose(tester);
    heard.clear();
    final from = tester.getCenter(cell(2));
    final drag = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 450));
    await drag.moveTo(from + const Offset(10, 10));
    await tester.pump();
    await drag.up();
    await tester.pumpAndSettle();

    expect(order(tester), [1, 2, 3, 4, 5, 6, 7, 8]);
    expect(heard, isEmpty);
    expect(
      tester
          .widget<TextButton>(
            find.ancestor(
              of: find.text('Desfazer'),
              matching: find.bySubtype<TextButton>(),
            ),
          )
          .onPressed,
      isNull,
    );
  });

  for (final onPage in [true, false]) {
    testWidgets('soltar ${onPage ? 'numa página' : 'fora'} para a rolagem', (
      tester,
    ) async {
      useScreen(tester);
      fakes.reader.pageCount = 600;
      await choose(tester);
      final drag = await tester.startGesture(tester.getCenter(cell(2)));
      await tester.pump(const Duration(milliseconds: 450));
      final area = tester.getRect(find.byType(CustomScrollView));
      // Abaixo da área que rola está o botão, que não recebe a página.
      await drag.moveTo(
        Offset(tester.getCenter(cell(2)).dx, area.bottom + (onPage ? -5 : 30)),
      );
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(offset(tester), greaterThan(0));
      await drag.up();
      await tester.pump(const Duration(milliseconds: 200));
      final stopped = offset(tester);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(offset(tester), stopped);
    });
  }

  testWidgets('os nomes vão isolados com FSI e PDI', (tester) async {
    useScreen(tester);
    final heard = listenAnnouncements(tester);
    fakes.picker.picked = [fakeFile('a\u2069b\u2066.pdf')];
    fakes.reader.features = {PdfFeature.signature};
    await choose(tester);
    // As marcas do próprio nome saem.
    const name = '\u2068ab.pdf\u2069';
    expect(heard.single, '$name, 8 páginas');
    expect(
      find.text('Assinatura: a de $name deixa de valer no arquivo novo.'),
      findsOneWidget,
    );
    await select(tester, 1);
    await tap(tester, find.text('Extrair'));
    // Com a faixa fora da vista, o primeiro toque só a mostra.
    if (fakes.writer.organized.isEmpty) {
      await tap(tester, find.text('Extrair'));
    }
    expect(find.text('1 página, extraída de $name'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    heard.clear();
    fakes.picker.picked = [fakeFile('c.pdf')];
    fakes.reader.failures['c.pdf'] = const PdfCorrupted();
    scrollTo(tester, 0);
    await tester.pumpAndSettle();
    await tap(tester, find.text('Trocar'));
    expect(heard.single, contains('\u2068c.pdf\u2069 está danificado'));
  });

  for (final (pages, scale) in [(1000, 1.353), (4999, 1.353), (4999, 2.0)]) {
    testWidgets('a página $pages girada cabe em 375 a ${scale}x', (
      tester,
    ) async {
      useScreen(tester, size: const Size(375, 667), textScale: scale);
      final handle = tester.ensureSemantics();
      fakes.reader.pageCount = pages;
      await choose(tester);
      scrollToEnd(tester);
      await tester.pumpAndSettle();
      await custom(tester, pages, 'Girar à direita');

      expect(find.text('$pages, girada'), findsOneWidget);
      expect(tester.takeException(), isNull);
      handle.dispose();
    });
  }

  testWidgets('o cabeçalho usa a cor do PDF', (tester) async {
    useScreen(tester);
    await pumpOrganize(tester, fakes);
    final title = tester.element(find.text('Organizar páginas'));
    expect(title.colors.plate, AppColors.light.pdfPlate);
  });

  for (final brightness in Brightness.values) {
    for (final (size, scale) in [
      (const Size(390, 844), 1.0),
      (const Size(320, 568), 1.0),
      (const Size(320, 568), 2.0),
    ]) {
      testWidgets(
        'todos os estados cabem em ${size.width.toInt()} a ${scale}x, '
        '${brightness.name}',
        (tester) async {
          useScreen(
            tester,
            size: size,
            textScale: scale,
            brightness: brightness,
          );
          Future<void> check() async {
            expect(tester.takeException(), isNull);
            await expectLater(tester, meetsGuideline(appliedContrast));
          }

          fakes.picker.picked = [
            fakeFile('relatorio-anual-associacao-de-moradores-2026.pdf'),
          ];
          fakes.reader
            ..pageCount = 2
            ..features = {PdfFeature.signature, PdfFeature.links};
          await pumpOrganize(tester, fakes, brightness: brightness);
          await check();
          await tap(tester, find.text('Escolher PDF'));
          await check();
          await select(tester, 1);
          await check();
          await select(tester, 2);
          await check();
          await select(tester, 2);

          fakes.writer.gate = Completer<void>();
          await tap(tester, find.text('Extrair'), settle: false);
          await tester.pumpAndSettle();
          if (fakes.writer.organized.isEmpty) {
            await tap(tester, find.text('Extrair'), settle: false);
          }
          await tester.pump(const Duration(milliseconds: 350));
          await tester.pumpAndSettle();
          expect(find.text('Cancelar'), findsOneWidget);
          await check();

          fakes.writer.failure = const PdfOutOfSpace();
          fakes.writer.gate!.complete();
          await tester.pumpAndSettle();
          await check();

          fakes.writer
            ..failure = null
            ..gate = null;
          await tap(tester, find.text('Tentar de novo'));
          expect(find.text('PDF pronto'), findsOneWidget);
          await check();
          expect(
            tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
            isNotNull,
          );
        },
      );
    }
  }
}

/// Um seletor que já devolveu os arquivos e ainda os está copiando.
class _CopyingPicker extends FakePdfFilePicker {
  _CopyingPicker() {
    gate = Completer<void>();
  }

  @override
  Future<Result<List<PickedFile>>> pickPdfs({
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  }) {
    onProgress?.call(const PdfProcessing(completed: 1, total: 4));
    return super.pickPdfs(cancellation: cancellation);
  }
}
