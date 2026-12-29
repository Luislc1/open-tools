import 'package:app/shared/theme/tokens.dart';
import 'package:app/shared/widgets/pixel_grid.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:flutter_test/flutter_test.dart';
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
