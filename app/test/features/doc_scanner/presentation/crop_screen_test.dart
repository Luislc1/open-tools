import 'dart:async';

import 'package:app/features/doc_scanner/domain/page_processor.dart';
import 'package:app/features/doc_scanner/presentation/crop/crop_editor.dart';
import 'package:app/features/doc_scanner/presentation/crop/crop_screen.dart';
import 'package:app/shared/theme/tokens.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:app/shared/widgets/privacy_cover.dart';
import 'package:app/shared/widgets/tool_header.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/pump_app.dart';
import '../support/fakes.dart';
import 'support.dart';

const _notConvex =
    'Os cantos não formam uma folha. Arraste até as linhas não se cruzarem.';
const _reset = 'Voltar ao recorte automático';
const _use = 'Usar este recorte';

void main() {
  setUpAll(loadAppFont);

  late FakePageProcessor processor;
  late FakeDecoder decoder;
  final page = ScanPage(
    id: 7,
    path: photoPath(1),
    corners: inset(0.1),
    automaticCorners: inset(0.1),
  );

  setUp(() {
    processor = FakePageProcessor();
    decoder = FakeDecoder();
  });

  Future<Returned<ScanPage>> open(
    WidgetTester tester, {
    Brightness brightness = Brightness.light,
    bool settle = true,
  }) => pumpRoute<ScanPage>(
    tester,
    CropScreen(processor: processor, page: page, decode: decoder.call),
    brightness: brightness,
    settle: settle,
  );

  Finder handle(ScanCorner corner) => find.byKey(CropEditor.handleKey(corner));
  Offset at(WidgetTester tester, ScanCorner corner) =>
      tester.getCenter(handle(corner));

  /// O tamanho da foto na tela, pelas alças de um recorte com folga de 10%.
  Size photo(WidgetTester tester) => Size(
    (at(tester, ScanCorner.topRight).dx - at(tester, ScanCorner.topLeft).dx) /
        0.8,
    (at(tester, ScanCorner.bottomLeft).dy - at(tester, ScanCorner.topLeft).dy) /
        0.8,
  );

  Future<void> drag(
    WidgetTester tester,
    ScanCorner corner,
    Offset delta,
  ) async {
    await tester.drag(handle(corner), delta, touchSlopX: 0, touchSlopY: 0);
    await tester.pumpAndSettle();
  }

  bool enabled(WidgetTester tester) =>
      tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed !=
      null;

  double scrolled(WidgetTester tester) =>
      tester.state<ScrollableState>(find.byType(Scrollable)).position.pixels;

  testWidgets('arrasta um canto e devolve a página ajustada', (tester) async {
    useScreen(tester);
    final returned = await open(tester);
    expect(find.text('Ajustar cantos'), findsOneWidget);
    final size = photo(tester);
    expect(size.width / size.height, moreOrLessEquals(0.75, epsilon: 0.001));

    await drag(
      tester,
      ScanCorner.topLeft,
      Offset(size.width * 0.1, size.height * 0.05),
    );
    await tester.tap(find.text(_use));
    await tester.pumpAndSettle();

    final corners = returned.value!.corners;
    expect(corners.topLeft.x, moreOrLessEquals(0.2, epsilon: 0.001));
    expect(corners.topLeft.y, moreOrLessEquals(0.15, epsilon: 0.001));
    expect(corners.bottomRight, page.corners.bottomRight);
    expect(returned.value!.id, 7);
    expect(decoder.made.single.debugDisposed, isTrue);
  });

  testWidgets('voltar não devolve nada', (tester) async {
    useScreen(tester);
    final returned = await open(tester);
    await drag(tester, ScanCorner.topLeft, const Offset(20, 20));
    await tester.tap(find.bySemanticsLabel('Voltar'));
    await tester.pumpAndSettle();
    expect(returned.closed, isTrue);
    expect(returned.value, isNull);
  });

  testWidgets('a lupa só aparece com o dedo na tela', (tester) async {
    useScreen(tester);
    await open(tester);
    expect(find.byKey(CropEditor.magnifierKey), findsNothing);
    final gesture = await tester.startGesture(at(tester, ScanCorner.topLeft));
    await tester.pumpAndSettle();
    final lens = tester.getCenter(find.byKey(CropEditor.magnifierKey));
    // Do lado oposto ao canto arrastado.
    expect(lens.dy, greaterThan(at(tester, ScanCorner.topLeft).dy + 100));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.byKey(CropEditor.magnifierKey), findsNothing);
  });

  testWidgets('com Reduzir Movimento, a lupa some sem transição', (
    tester,
  ) async {
    useScreen(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(reduceMotion: true);
    await open(tester);
    final gesture = await tester.startGesture(at(tester, ScanCorner.topLeft));
    await tester.pump();
    await gesture.up();
    await tester.pump();
    await tester.pump();
    expect(find.byKey(CropEditor.magnifierKey), findsNothing);
  });

  testWidgets('cantos inválidos: motivo ao soltar e ação desligada', (
    tester,
  ) async {
    useScreen(tester);
    final heard = listenAnnouncements(tester);
    final returned = await open(tester);
    final size = photo(tester);
    final gesture = await tester.startGesture(at(tester, ScanCorner.topLeft));
    await gesture.moveBy(Offset(size.width * 0.75, size.height * 0.75));
    await tester.pump();
    expect(find.text(_notConvex), findsOneWidget);
    expect(heard, isEmpty);

    await gesture.up();
    await tester.pumpAndSettle();
    expect(heard, [_notConvex]);
    expect(enabled(tester), isFalse);
    expect(returned.closed, isFalse);
  });

  testWidgets('a foto não muda de tamanho durante o arrasto', (tester) async {
    useScreen(tester);
    await open(tester);
    const still = [
      ScanCorner.topRight,
      ScanCorner.bottomRight,
      ScanCorner.bottomLeft,
    ];
    List<Offset> others() => [for (final corner in still) at(tester, corner)];
    final before = others();
    final size = photo(tester);
    final gesture = await tester.startGesture(at(tester, ScanCorner.topLeft));
    await gesture.moveBy(Offset(size.width * 0.5, size.height * 0.5));
    await tester.pump();
    await tester.pump();
    expect(find.text(_notConvex), findsOneWidget);
    expect(others(), before);

    await gesture.up();
    await tester.pumpAndSettle();
    // Solto, a foto cede lugar ao aviso.
    expect(others(), isNot(before));

    // O aviso some no meio do arrasto, e a foto também não cresce.
    final invalid = others();
    final back = await tester.startGesture(at(tester, ScanCorner.topLeft));
    await back.moveBy(Offset(-size.width * 0.5, -size.height * 0.5));
    await tester.pump();
    await tester.pump();
    expect(find.text(_notConvex), findsNothing);
    expect(others(), invalid);
    await back.up();
    await tester.pumpAndSettle();
  });

  testWidgets('o segundo dedo não move outro canto', (tester) async {
    useScreen(tester);
    await open(tester);
    final other = at(tester, ScanCorner.bottomRight);
    final first = await tester.startGesture(at(tester, ScanCorner.topLeft));
    final second = await tester.startGesture(other);
    await second.moveBy(const Offset(-40, -40));
    await tester.pump();
    expect(at(tester, ScanCorner.bottomRight), other);
    await second.up();

    final start = at(tester, ScanCorner.topLeft);
    await first.moveBy(const Offset(20, 20));
    await tester.pump();
    expect(
      at(tester, ScanCorner.topLeft),
      offsetMoreOrLessEquals(start + const Offset(20, 20), epsilon: 0.01),
    );
    await first.up();
  });

  testWidgets('o canto na beirada mantém o toque de 48 dentro da área', (
    tester,
  ) async {
    useScreen(tester);
    await open(tester);
    await drag(tester, ScanCorner.topLeft, const Offset(-200, 0));
    final area = tester.getRect(find.byType(CropEditor));
    final touch = tester.getRect(handle(ScanCorner.topLeft));
    expect(touch.size, const Size(48, 48));
    expect(touch.left, greaterThanOrEqualTo(area.left));
  });

  testWidgets('volta ao recorte automático', (tester) async {
    useScreen(tester);
    final heard = listenAnnouncements(tester);
    await open(tester);
    final before = at(tester, ScanCorner.topLeft);
    TextButton button() =>
        tester.widget(find.widgetWithText(TextButton, _reset));
    expect(button().onPressed, isNull);

    await drag(tester, ScanCorner.topLeft, const Offset(30, 30));
    await tester.tap(find.text(_reset));
    await tester.pumpAndSettle();

    expect(at(tester, ScanCorner.topLeft), before);
    expect(button().onPressed, isNull);
    expect(heard, ['Voltou ao recorte automático']);
  });

  testWidgets('arrastar um canto não rola a tela; o erro aparece ao soltar', (
    tester,
  ) async {
    useScreen(tester, size: const Size(320, 568), textScale: 2);
    await open(tester);
    final size = photo(tester);
    final gesture = await tester.startGesture(at(tester, ScanCorner.topLeft));
    for (var i = 0; i < 5; i++) {
      await gesture.moveBy(Offset(size.width * 0.15, size.height * 0.15));
      await tester.pump();
    }
    expect(scrolled(tester), 0);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(scrolled(tester), greaterThan(0));
    expect(
      tester.getBottomLeft(find.text(_notConvex)).dy,
      lessThanOrEqualTo(568),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('arrastar o canto para cima não rola a tela', (tester) async {
    useScreen(tester, size: const Size(320, 568), textScale: 2);
    await open(tester);
    await drag(tester, ScanCorner.topLeft, const Offset(0, -40));
    expect(scrolled(tester), 0);
  });

  testWidgets('o VoiceOver move cada canto e diz a posição', (tester) async {
    useScreen(tester);
    final semantics = tester.ensureSemantics();
    final heard = listenAnnouncements(tester);
    final returned = await open(tester);

    const names = [
      'Canto de cima, à esquerda',
      'Canto de cima, à direita',
      'Canto de baixo, à direita',
      'Canto de baixo, à esquerda',
    ];
    for (final name in names) {
      expect(find.bySemanticsLabel(name), findsOneWidget);
    }

    SemanticsNode node() => tester.getSemantics(handle(ScanCorner.topLeft));
    expect(node().value, 'a 10% da esquerda e 10% do alto');
    expect(node().increasedValue, 'a 10% da esquerda e 9% do alto');

    void act(SemanticsAction action, [Object? args]) =>
        tester.binding.performSemanticsAction(
          SemanticsActionEvent(
            type: action,
            nodeId: node().id,
            viewId: tester.view.viewId,
            arguments: args,
          ),
        );
    void custom(String label) => act(
      SemanticsAction.customAction,
      CustomSemanticsAction.getIdentifier(CustomSemanticsAction(label: label)),
    );

    act(SemanticsAction.increase);
    await tester.pump();
    expect(node().value, 'a 10% da esquerda e 9% do alto');
    act(SemanticsAction.decrease);
    await tester.pump();
    // O valor já é lido pelo sistema.
    expect(heard, isEmpty);

    custom('Mover para a direita');
    await tester.pump();
    custom('Mover para baixo');
    await tester.pump();
    expect(node().value, 'a 11% da esquerda e 11% do alto');
    expect(
      heard.last,
      'Canto de cima, à esquerda, a 11% da esquerda e 11% do alto',
    );
    custom('Mover para a esquerda');
    custom('Mover para cima');
    await tester.pumpAndSettle();
    expect(node().value, 'a 10% da esquerda e 10% do alto');

    await tester.tap(find.text(_use));
    await tester.pumpAndSettle();
    expect(returned.value, page);
    semantics.dispose();
  });

  testWidgets('carregando, falha e tentar de novo', (tester) async {
    useScreen(tester);
    processor.gate = Completer<void>();
    processor.failures[page.path] = const ScanOutOfMemory();
    await open(tester, settle: false);
    expect(find.text('Abrindo a foto'), findsOneWidget);
    expect(enabled(tester), isFalse);

    processor.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.textContaining('ficou sem memória'), findsOneWidget);
    expect(find.textContaining(page.path), findsNothing);

    processor.failures.clear();
    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();
    expect(handle(ScanCorner.topLeft), findsOneWidget);
    expect(enabled(tester), isTrue);
  });

  testWidgets('usa a cor do digitalizador e cobre a tela ao sair', (
    tester,
  ) async {
    useScreen(tester);
    await open(tester);
    expect(
      tester.element(find.byType(ToolHeader)).colors.plate,
      AppColors.light.scannerPlate,
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.byKey(PrivacyCover.coverKey), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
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
      await open(tester, brightness: brightness);
      for (final corner in ScanCorner.values) {
        expect(tester.getSize(handle(corner)), const Size(48, 48));
      }
      await tester.scrollUntilVisible(find.text(_use), 100);
      await tester.pumpAndSettle();
      expect(find.text(_reset), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
