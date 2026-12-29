import 'dart:math';

import 'package:app/app/navigation/glass_bar.dart';
import 'package:app/shared/theme/tokens.dart';
import 'package:app/shared/widgets/line_icon.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_tool_module.dart';
import '../support/pump_app.dart';

Finder inBar(Type type) =>
    find.descendant(of: find.byType(GlassBar), matching: find.byType(type));

Finder item(String label) =>
    find.ancestor(of: tab(label), matching: find.byType(InkWell));

/// Fundo do contorno da barra.
BoxDecoration surface(WidgetTester tester) => tester
    .widgetList<Container>(inBar(Container))
    .map((container) => container.decoration)
    .whereType<BoxDecoration>()
    .first;

void main() {
  setUpAll(loadAppFont);

  for (final brightness in Brightness.values) {
    final colors = brightness == Brightness.light
        ? AppColors.light
        : AppColors.dark;

    testWidgets('é de vidro no tema ${brightness.name}', (tester) async {
      useScreen(tester, brightness: brightness);
      await pumpApp(tester);

      expect(inBar(BackdropFilter), findsOneWidget);
      expect(surface(tester).color, colors.glass.tint);
      expect(tester.getRect(item('Menu')).height, AppBarGlass.itemHeight);
      // Flutua: 20 de cada lado, 26 da base e 66 de altura.
      expect(
        tester.getRect(inBar(ClipRRect)),
        const Rect.fromLTRB(20, 844 - 26 - 66, 390 - 20, 844 - 26),
      );
    });

    testWidgets('fica opaca com mais contraste no tema ${brightness.name}', (
      tester,
    ) async {
      useScreen(tester, brightness: brightness, highContrast: true);
      await pumpApp(tester);

      expect(inBar(BackdropFilter), findsNothing);
      expect(surface(tester).color, colors.background);
      expect((surface(tester).border! as Border).top.color, colors.ink);
      expect(
        tester
            .widget<Material>(
              find
                  .ancestor(of: item('Menu'), matching: find.byType(Material))
                  .first,
            )
            .color,
        colors.opaqueBar.selected,
      );
    });
  }

  testWidgets('o item atual da barra usa o ícone cheio', (tester) async {
    useScreen(tester);
    await pumpApp(tester);
    Color? fill(String label) => tester
        .widget<LineIcon>(
          find.descendant(
            of: find
                .ancestor(of: tab(label), matching: find.byType(Column))
                .first,
            matching: find.byType(LineIcon),
          ),
        )
        .fill;

    expect(fill('Menu'), isNotNull);
    expect(fill('Perfil'), isNull);
  });

  testWidgets('o VoiceOver lê os três itens e marca o atual', (tester) async {
    final handle = tester.ensureSemantics();
    useScreen(tester);
    await pumpApp(tester);

    Matcher bar(String label, {required bool selected}) => isSemantics(
      label: label,
      isButton: true,
      hasSelectedState: true,
      isSelected: selected,
      hasTapAction: true,
    );

    expect(tester.getSemantics(tab('Menu')), bar('Menu', selected: true));
    expect(
      tester.getSemantics(tab('Histórico')),
      bar('Histórico', selected: false),
    );

    await tester.tap(tab('Perfil'));
    await tester.pumpAndSettle();

    expect(tester.getSemantics(tab('Perfil')), bar('Perfil', selected: true));
    expect(tester.getSemantics(tab('Menu')), bar('Menu', selected: false));
    handle.dispose();
  });

  for (final width in [390.0, 320.0]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets(
        'telas com fonte ${(scale * 100).round()}% em ${width.round()} de largura',
        (tester) async {
          final size = Size(width, width == 320 ? 568 : 844);
          useScreen(tester, size: size, textScale: scale);
          await pumpApp(
            tester,
            modules: const [FakeToolModule(id: 'qr', title: 'QR Code')],
          );

          for (final label in ['Histórico', 'Perfil', 'Menu']) {
            await tester.tap(tab(label));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

          // O rótulo amplia junto, sem o limite de 130% do NavigationBar.
          expect(
            tester.getSize(tab('Perfil')).height,
            moreOrLessEquals(
              (12 * min(scale, 1.5) * 1.2).roundToDouble(),
              epsilon: 1,
            ),
          );
          final side = scale >= 1.5 ? 12.0 : 20.0;
          expect(tester.getRect(inBar(ClipRRect)).left, side);
          // Itens dentro da tela e com área de toque.
          for (final label in ['Menu', 'Histórico', 'Perfil']) {
            final rect = tester.getRect(item(label));
            expect(rect.height, greaterThanOrEqualTo(AppSizes.minTouch));
            expect(rect.width, greaterThanOrEqualTo(AppSizes.minTouch));
            final text = tester.getRect(tab(label));
            expect(
              text.center.dx,
              moreOrLessEquals(rect.center.dx, epsilon: 1),
            );
          }
        },
      );
    }
  }

  for (final (scale, slack) in [(1.0, 116.0), (2.0, 130.0)]) {
    testWidgets('a rolagem termina acima da barra, com folga de $slack', (
      tester,
    ) async {
      // Baixa o bastante para o início precisar rolar.
      useScreen(tester, size: const Size(390, 500), textScale: scale);
      await pumpApp(tester);
      final footer = find.text('Tudo é feito no seu aparelho.');

      await tester.scrollUntilVisible(footer, 200);
      await tester.drag(find.byType(ListView), const Offset(0, -2000));
      await tester.pumpAndSettle();

      final bottom = tester.getRect(footer).bottom;
      expect(bottom, lessThan(tester.getRect(inBar(ClipRRect)).top));
      expect(bottom, moreOrLessEquals(500 - slack, epsilon: 1));
    });
  }

  testWidgets('em paisagem respeita a área segura dos lados', (tester) async {
    useScreen(tester, size: const Size(844, 390));
    const safe = FakeViewPadding(left: 47, right: 47, bottom: 21);
    tester.view.padding = safe;
    tester.view.viewPadding = safe;
    await pumpApp(tester);

    final bar = tester.getRect(inBar(ClipRRect));
    expect(bar.left, 47 + AppBarGlass.sideMargin);
    expect(bar.right, 844 - 47 - AppBarGlass.sideMargin);
  });

  testWidgets('o conteúdo passa por trás da barra', (tester) async {
    useScreen(tester);
    await pumpApp(tester);

    expect(tester.getRect(find.byType(ListView)).bottom, 844);
  });
}
