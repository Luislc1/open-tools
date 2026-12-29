import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/qr_generator/domain/qr_style.dart';
import 'package:app/features/qr_generator/presentation/preview/appearance_actions.dart';
import 'package:app/features/qr_generator/presentation/preview/qr_preview.dart';
import 'package:app/features/qr_generator/presentation/style/qr_style_screen.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/pump_app.dart';
import '../support/fakes.dart';

void main() {
  setUpAll(loadAppFont);

  Finder input(String label) => find.descendant(
    of: find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.label == label,
    ),
    matching: find.byType(TextField),
  );

  /// Seleciona tudo no campo e cola [text].
  Future<QrColor> paste(WidgetTester tester, String label, String text) async {
    useScreen(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: const [Locale('pt', 'BR')],
        locale: const Locale('pt', 'BR'),
        home: QrStyleScreen(
          target: QrStyleTarget.code,
          style: const QrStyle(),
          encoder: FakeQrEncoder(),
          picker: FakeLogoPicker(),
        ),
      ),
    );
    await tester.showKeyboard(input(label));
    final controller = tester.widget<TextField>(input(label)).controller!;
    controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: controller.text.length,
    );
    await tester.pump();
    tester.testTextInput.updateEditingValue(
      TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      ),
    );
    await tester.pumpAndSettle();
    return tester.widget<QrPreview>(find.byType(QrPreview)).style.codeColor;
  }

  for (final (field, text) in [
    ('HEX', '#1234567'),
    ('HEX', '#FF8800FF'),
    ('Vermelho', '2550'),
    ('Vermelho', '1000'),
    ('HEX', '#FF8800${' ' * 80}x'),
    ('Vermelho', '${' ' * 61}2550'),
  ]) {
    testWidgets('colar "$text" em $field não altera a cor', (tester) async {
      expect((await paste(tester, field, text)).hex, '#000000');
    });
  }

  String kept(WidgetTester tester) =>
      tester.widget<TextField>(input('HEX')).controller!.text;

  testWidgets('o corte não parte um emoji no limite', (tester) async {
    final text = '${'a' * 63}\u{1F35E}\u{1F35E}';
    expect((await paste(tester, 'HEX', text)).hex, '#000000');
    expect(tester.takeException(), isNull);
    // O emoji tem duas unidades e não cabe inteiro nas 64.
    expect(kept(tester), '${'a' * 63}…');
  });

  testWidgets('um caractere com milhares de acentos não passa do teto', (
    tester,
  ) async {
    final text = '#FF8800a${'\u0301' * 5000}';
    expect((await paste(tester, 'HEX', text)).hex, '#000000');
    expect(kept(tester), '#FF8800…');
  });

  testWidgets('colar canal com espaço antes vale', (tester) async {
    expect((await paste(tester, 'Vermelho', ' 200')).hex, '#C80000');
  });

  testWidgets('colar HEX com espaço antes não corta o último dígito', (
    tester,
  ) async {
    expect((await paste(tester, 'HEX', ' #FF8800')).hex, '#FF8800');
  });
}
