import 'package:app/app/navigation/glass_bar.dart';
import 'package:app/shared/theme/tokens.dart';
import 'package:app/shared/widgets/pixel_grid.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_tool_module.dart';
import '../support/pump_app.dart';

const qr = FakeToolModule(
  id: 'qr',
  title: 'QR Code',
  summary: 'Link, texto, Wi-Fi e contato',
);

/// Cor de fundo do item que mostra [name].
Color? cellColor(WidgetTester tester, String name) => tester
    .widget<Material>(
      find.ancestor(of: find.text(name), matching: find.byType(Material)).first,
    )
    .color;

/// Palavras do menu que aparecem em mais de uma linha.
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

void main() {
  setUpAll(loadAppFont);

  testWidgets('ferramenta pronta em destaque invertido, planejada em cinza', (
    tester,
  ) async {
    useScreen(tester);
    await pumpApp(tester, modules: const [qr]);

    expect(find.text('Link, texto, Wi-Fi e contato'), findsOneWidget);
    expect(cellColor(tester, 'QR Code'), AppColors.light.ink);
    expect(cellColor(tester, 'PDF'), AppColors.light.background);
    expect(
      tester.widget<Text>(find.text('PDF')).style!.color,
      AppColors.light.secondary,
    );
    expect(find.text('Tudo é feito no seu aparelho.'), findsNothing);
  });

  testWidgets('com várias prontas nenhuma fica invertida', (tester) async {
    useScreen(tester);
    await pumpApp(
      tester,
      modules: const [
        qr,
        FakeToolModule(id: 'pdf'),
      ],
    );

    expect(cellColor(tester, 'QR Code'), AppColors.light.background);
    expect(
      tester.widget<Text>(find.text('QR Code')).style!.color,
      AppColors.light.ink,
    );
  });

  testWidgets('grade de duas colunas, com itens de 202 e ícone de 66', (
    tester,
  ) async {
    useScreen(tester);
    await pumpApp(tester);

    final left = tester.getTopLeft(find.text('QR Code'));
    final right = tester.getTopLeft(find.text('PDF'));
    expect(left.dx, 20);
    expect(right.dx, 215);
    expect(
      tester
          .getSize(
            find.ancestor(of: find.text('PDF'), matching: find.byType(InkWell)),
          )
          .height,
      202,
    );
    // Os dois primeiros são o símbolo da marca e o do QR Code.
    expect(tester.getSize(find.byType(PixelGrid).at(1)).width, 66);
  });

  for (final (width, scale, columns, beside) in [
    (390.0, 1.0, 2, false),
    (390.0, 1.3, 1, true),
    (390.0, 2.0, 1, true),
    (320.0, 1.0, 1, true),
    (320.0, 1.3, 1, true),
    (360.0, 1.8, 1, false),
    (375.0, 1.8, 1, true),
    (375.0, 2.0, 1, false),
    (320.0, 2.0, 1, false),
  ]) {
    testWidgets('em $width com fonte $scale usa $columns coluna(s)', (
      tester,
    ) async {
      useScreen(tester, size: Size(width, 844), textScale: scale);
      await pumpApp(tester);

      final name = tester.getTopLeft(find.text('QR Code'));
      final icon = tester.getRect(find.byType(PixelGrid).at(1));
      expect(name.dx > icon.right, beside);
      final pdf = tester.getTopLeft(find.text('PDF'));
      expect(pdf.dy == name.dy, columns == 2);
      expect(tester.takeException(), isNull);
    });
  }

  for (final width in [320.0, 360.0, 375.0, 390.0, 402.0, 430.0, 440.0]) {
    for (final scale in [1.0, 1.3, 1.5, 1.8, 2.0]) {
      testWidgets('nenhuma palavra do menu é partida: $width x$scale', (
        tester,
      ) async {
        useScreen(tester, size: Size(width, 3000), textScale: scale);
        await pumpApp(tester, modules: const [qr]);

        expect(brokenWords(tester), isEmpty);
        expect(find.text('Calculadoras'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('toque duplo na ferramenta abre uma tela só', (tester) async {
    useScreen(tester);
    await pumpApp(tester, modules: const [qr]);
    final at = tester.getCenter(find.text('QR Code'));

    await tester.tapAt(at);
    await tester.pump(const Duration(milliseconds: 40));
    await tester.tapAt(at);
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.text('Tela de qr').last)).pop();
    await tester.pumpAndSettle();

    expect(find.byType(GlassBar), findsOneWidget);
  });

  testWidgets('nome e endereço longos não estouram', (tester) async {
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

    expect(tester.getSize(find.text('Open Tool')).height, lessThan(32 * 1.5));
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
    await pumpApp(tester, modules: const [qr]);
    await tester.tap(tab('Histórico'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Criar QR Code'));
    await tester.pumpAndSettle();

    expect(find.text('Tela de qr'), findsOneWidget);
  });
}
