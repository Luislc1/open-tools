import 'package:app/app/theme/app_theme.dart';
import 'package:app/main.dart';
import 'package:app/shared/theme/tokens.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/pump_app.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance() + 0.05, y = b.computeLuminance() + 0.05;
  return x > y ? x / y : y / x;
}

void main() {
  setUpAll(loadAppFont);

  for (final (brightness, colors) in [
    (Brightness.light, AppColors.light),
    (Brightness.dark, AppColors.dark),
  ]) {
    test('o tema ${brightness.name} usa as cores dos tokens', () {
      final theme = buildAppTheme(brightness);

      expect(theme.scaffoldBackgroundColor, colors.background);
      expect(theme.colorScheme.onSurface, colors.ink);
      expect(theme.colorScheme.error, colors.error);
      expect(theme.textTheme.bodyMedium!.fontFamily, AppText.family);
      expect(theme.extension<AppColors>(), same(colors));
    });

    test('textos e controles do tema ${brightness.name} têm contraste', () {
      final on = colors.background;
      for (final text in [colors.ink, colors.secondary, colors.error]) {
        expect(contrast(text, on), greaterThanOrEqualTo(4.5));
      }
      expect(contrast(colors.control, on), greaterThanOrEqualTo(3));
      for (final (text, under) in [
        (colors.ink, colors.soft),
        (colors.secondary, colors.disabled),
        (colors.onPlate, colors.plate),
        (colors.onPlate, colors.pdfPlate),
        (colors.onPlate, colors.scannerPlate),
        (colors.onShortcut, colors.shortcut),
        (colors.background, colors.ink),
      ]) {
        expect(contrast(text, under), greaterThanOrEqualTo(4.5));
      }
      for (final plate in [
        colors.plate,
        colors.pdfPlate,
        colors.scannerPlate,
      ]) {
        expect(contrast(plate, on), greaterThanOrEqualTo(3));
      }
    });

    test('a barra do tema ${brightness.name} é legível sobre o pior fundo', () {
      final behind = brightness == Brightness.light
          ? Colors.black
          : Colors.white;
      final glass = Color.alphaBlend(colors.glass.tint, behind);
      final selected = Color.alphaBlend(colors.glass.selected, glass);

      expect(contrast(colors.ink, glass), greaterThanOrEqualTo(4.5));
      expect(
        contrast(colors.glass.onSelected, selected),
        greaterThanOrEqualTo(4.5),
      );
    });
  }

  testWidgets(
    'o app acompanha o tema do sistema, inclusive a barra de status',
    (tester) async {
      useScreen(tester);
      await pumpApp(tester);

      Color background() =>
          Theme.of(tester.element(find.text('Open Tool')))
              .scaffoldBackgroundColor;

      expect(background(), AppColors.light.background);
      expect(SystemChrome.latestStyle!.statusBarBrightness, Brightness.light);

      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();

      expect(background(), AppColors.dark.background);
      expect(SystemChrome.latestStyle!.statusBarBrightness, Brightness.dark);
    },
  );

  testWidgets('o app amplia o texto até 200%', (tester) async {
    useScreen(tester, textScale: 3);
    await pumpApp(tester);

    final context = tester.element(find.text('Menu'));
    expect(AppTextScale.of(context), 2);
  });

  testWidgets('os dois pesos da Barlow saem diferentes', (tester) async {
    final widths = [
      for (final weight in [FontWeight.w400, FontWeight.w600])
        (TextPainter(
          text: TextSpan(
            text: 'Converter arquivos e Calculadoras',
            style: AppText.body.copyWith(fontWeight: weight),
          ),
          textDirection: TextDirection.ltr,
        )..layout()).width,
    ];

    for (var i = 1; i < widths.length; i++) {
      expect(widths[i], greaterThan(widths[i - 1]));
    }
  });

  testWidgets('a licença das fontes entra nas licenças de terceiros', (
    tester,
  ) async {
    registerFontLicense();

    final entry = await tester.runAsync(
      () => LicenseRegistry.licenses.firstWhere(
        (entry) => entry.packages.contains(AppText.condensed),
      ),
    );

    expect(entry!.packages, contains(AppText.family));
    final text = entry.paragraphs.map((p) => p.text).join(' ');
    expect(text, contains('The Barlow Project Authors'));
    expect(text, contains('SIL OPEN FONT LICENSE Version 1.1'));
  });
}
