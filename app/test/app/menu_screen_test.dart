import 'package:app/app/navigation/glass_bar.dart';
import 'package:app/core/module/tool_module.dart';
import 'package:app/shared/theme/tokens.dart';
import 'package:app/shared/widgets/line_icon.dart';
import 'package:app/shared/widgets/plate.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_tool_module.dart';
import '../support/pump_app.dart';

const labels = ['Wi-Fi', 'Link', 'Texto', 'Contato'];

/// Um módulo com atalhos, como o do QR Code vai ser.
final qr = FakeToolModule(
  id: 'qr',
  title: 'QR Code',
  summary: 'Para Wi-Fi, link, texto ou contato',
  shortcuts: [
    for (final (index, label) in labels.indexed)
      ToolShortcut(
        path: '/qr?tipo=$index',
        label: (_) => label,
        icon: LineIcons.link,
      ),
  ],
  customRoutes: [
    GoRoute(
      path: '/qr',
      builder: (context, state) => Scaffold(
        appBar: AppBar(),
        body: Text('tipo ${state.uri.queryParameters['tipo']}'),
      ),
    ),
  ],
);

/// Palavras do início que aparecem em mais de uma linha.
List<String> brokenWords(WidgetTester tester) {
  final broken = <String>[];
  final paragraphs = find.descendant(
    of: find.byType(ListView),
    matching: find.byType(RichText),
  );
  for (final element in paragraphs.evaluate()) {
    final paragraph = element.renderObject! as RenderParagraph;
    final text = paragraph.text.toPlainText();
    for (final word in RegExp(r'[^\s-]+').allMatches(text)) {
      final lines = paragraph
          .getBoxesForSelection(
            TextSelection(baseOffset: word.start, extentOffset: word.end),
          )
          .map((box) => box.top.round())
          .toSet();
      if (lines.length > 1) broken.add(word[0]!);
    }
  }
  return broken;
}

Finder shortcut(String label) =>
    find.ancestor(of: find.text(label), matching: find.byType(Material)).first;

void main() {
  setUpAll(loadAppFont);

  testWidgets('sem ferramenta pronta: só o nome, "Em breve" e o rodapé', (
    tester,
  ) async {
    useScreen(tester);
    await pumpApp(tester);

    expect(find.byType(Plate), findsNothing);
    expect(find.text('Open Tool'), findsOneWidget);
    expect(find.text('Em breve'), findsOneWidget);
    expect(find.text('QR Code'), findsOneWidget);
    expect(find.text('Tudo é feito no seu aparelho.'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('PDF')).style!.color,
      AppColors.light.secondary,
    );
    // Cabe em 390 x 844 acima da barra.
    expect(
      tester.getBottomLeft(find.text('Tudo é feito no seu aparelho.')).dy,
      lessThan(844 - 26 - 66),
    );
  });

  testWidgets('a placa mostra a ferramenta com os quatro atalhos', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    useScreen(tester);
    await pumpApp(tester, modules: [qr]);

    expect(find.byType(Plate), findsOneWidget);
    expect(find.text('Para Wi-Fi, link, texto ou contato'), findsOneWidget);
    // O módulo tira o "QR Code" da lista "Em breve".
    expect(find.text('QR Code'), findsOneWidget);
    final tops = {for (final l in labels) tester.getTopLeft(shortcut(l)).dy};
    expect(tops, hasLength(1));
    expect(tester.getSize(shortcut('Wi-Fi')).height, AppPlate.shortcutHeight);
    for (final label in labels) {
      expect(
        tester.getSemantics(find.text(label)),
        isSemantics(label: label, isButton: true, hasTapAction: true),
      );
    }
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });

  testWidgets('cada atalho abre a sua rota, sem a barra', (tester) async {
    useScreen(tester);
    await pumpApp(tester, modules: [qr]);

    for (final (index, label) in labels.indexed) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(find.text('tipo $index'), findsOneWidget);
      expect(find.byType(GlassBar), findsNothing);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    }
    expect(find.byType(GlassBar), findsOneWidget);
  });

  testWidgets('o atalho fica mais claro enquanto pressionado', (tester) async {
    useScreen(tester);
    await pumpApp(tester, modules: [qr]);
    double opacity() => tester
        .widget<Opacity>(
          find.ancestor(of: find.text('Link'), matching: find.byType(Opacity)),
        )
        .opacity;

    final touch = await tester.startGesture(
      tester.getCenter(find.text('Link')),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(opacity(), AppMotion.pressedOpacity);
    await touch.cancel();
    await tester.pumpAndSettle();
    expect(opacity(), 1);
  });

  testWidgets('a segunda ferramenta pronta é uma placa de contorno', (
    tester,
  ) async {
    useScreen(tester);
    await pumpApp(
      tester,
      modules: [
        qr,
        const FakeToolModule(id: 'pdf', title: 'PDF'),
      ],
    );

    expect(find.byType(Plate), findsOneWidget);
    expect(find.text('PDF'), findsOneWidget);
    await tester.tap(find.text('PDF'));
    await tester.pumpAndSettle();
    expect(find.text('Tela de pdf'), findsOneWidget);
  });

  for (final (width, scale, perLine, columns) in [
    (390.0, 1.0, 4, 2),
    (375.0, 1.0, 4, 2),
    (375.0, 1.3, 2, 2),
    (375.0, 1.4, 2, 1),
    (320.0, 1.0, 2, 2),
    (320.0, 1.3, 2, 1),
    (390.0, 2.0, 2, 1),
  ]) {
    testWidgets('em $width com fonte $scale: atalhos de $perLine em '
        '$perLine e "Em breve" em $columns', (tester) async {
      useScreen(tester, size: Size(width, 3000), textScale: scale);
      await pumpApp(tester, modules: [qr]);

      final first = tester.getTopLeft(shortcut('Wi-Fi')).dy;
      expect(
        labels.where((l) => tester.getTopLeft(shortcut(l)).dy == first),
        hasLength(perLine),
      );
      expect(
        tester.getTopLeft(find.text('PDF')).dy ==
            tester.getTopLeft(find.text('Digitalizar')).dy,
        columns == 2,
      );
      expect(tester.takeException(), isNull);
    });
  }

  for (final width in [320.0, 375.0, 390.0, 430.0]) {
    for (final scale in [1.0, 1.3, 1.5, 2.0]) {
      testWidgets('nenhuma palavra do início é partida: $width x$scale', (
        tester,
      ) async {
        useScreen(tester, size: Size(width, 3000), textScale: scale);
        await pumpApp(
          tester,
          modules: [
            qr,
            const FakeToolModule(title: 'Calculadoras 2'),
          ],
        );

        expect(brokenWords(tester), isEmpty);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('toque duplo no atalho abre uma tela só', (tester) async {
    useScreen(tester);
    await pumpApp(tester, modules: [qr]);
    final at = tester.getCenter(find.text('Wi-Fi'));

    await tester.tapAt(at);
    await tester.pump(const Duration(milliseconds: 40));
    await tester.tapAt(at);
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.text('tipo 0').last)).pop();
    await tester.pumpAndSettle();

    expect(find.byType(GlassBar), findsOneWidget);
  });

  testWidgets('nome e descrição longos não estouram', (tester) async {
    useScreen(tester, size: const Size(320, 568), textScale: 2);
    await pumpApp(
      tester,
      modules: const [
        FakeToolModule(
          title: 'Ferramenta com um nome realmente muito comprido',
          summary: 'https://exemplo.com.br/um/endereco/sem/espacos/que/segue',
        ),
      ],
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('o app não mostra a faixa de depuração', (tester) async {
    await pumpApp(tester);

    expect(find.byType(CheckedModeBanner), findsNothing);
  });

  testWidgets('o nome do app não amplia', (tester) async {
    useScreen(tester, textScale: 2);
    await pumpApp(tester);

    expect(tester.getSize(find.text('Open Tool')).height, lessThan(40 * 1.5));
  });

  testWidgets('o histórico vazio só oferece criar com o módulo registrado', (
    tester,
  ) async {
    useScreen(tester);
    await pumpApp(tester);
    await tester.tap(tab('Histórico'));
    await tester.pumpAndSettle();
    expect(find.byType(PrimaryButton), findsNothing);
  });

  testWidgets('o histórico vazio abre o QR Code', (tester) async {
    useScreen(tester);
    await pumpApp(tester, modules: const [FakeToolModule(id: 'qr')]);
    await tester.tap(tab('Histórico'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Criar QR Code'));
    await tester.pumpAndSettle();

    expect(find.text('Tela de qr'), findsOneWidget);
  });

  testWidgets('o atalho pressionado vai inteiro a 80%', (tester) async {
    useScreen(tester);
    await pumpApp(tester, modules: [qr]);

    final finger = await tester.startGesture(
      tester.getCenter(find.text('Wi-Fi')),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();

    // A opacidade envolve o Material que pinta a face branca.
    final face = find
        .ancestor(of: find.text('Wi-Fi'), matching: find.byType(Material))
        .first;
    final opacity = find.ancestor(of: face, matching: find.byType(Opacity));
    expect(tester.widget<Opacity>(opacity.first).opacity, 0.8);
    expect(tester.widget<Material>(face).color, AppColors.light.shortcut);
    await finger.cancel();
    await tester.pumpAndSettle();
  });
}
