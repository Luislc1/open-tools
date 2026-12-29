import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/qr_generator/domain/qr_matrix.dart';
import 'package:app/features/qr_generator/domain/qr_style.dart';
import 'package:app/features/qr_generator/presentation/preview/qr_preview.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/pump_app.dart';
import '../support/fakes.dart';

void main() {
  setUpAll(loadAppFont);

  Future<void> pumpPreview(WidgetTester tester, QrMatrix? matrix) =>
      tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(Brightness.light),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: const [Locale('pt', 'BR')],
          locale: const Locale('pt', 'BR'),
          home: Center(
            child: SizedBox(
              width: 250,
              child: QrPreview(
                matrix: matrix,
                style: const QrStyle(),
                semanticLabel: 'QR Code',
              ),
            ),
          ),
        ),
      );

  testWidgets('o código se forma em 240 ms só na primeira vez', (tester) async {
    await pumpPreview(tester, null);
    await pumpPreview(tester, fakeMatrix(21));
    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pump(const Duration(milliseconds: 121));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);

    // Depois, troca direto, mesmo que o código tenha sumido no meio.
    for (final matrix in [fakeMatrix(25), null, fakeMatrix(29)]) {
      await pumpPreview(tester, matrix);
      expect(tester.hasRunningAnimations, isFalse);
    }
  });

  testWidgets('um código que já abre pronto não anima', (tester) async {
    await pumpPreview(tester, fakeMatrix(21));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('com Reduzir Movimento, aparece inteiro', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(reduceMotion: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await pumpPreview(tester, null);

    await pumpPreview(tester, fakeMatrix(21));

    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('ligar Reduzir Movimento no meio mostra o código inteiro', (
    tester,
  ) async {
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await pumpPreview(tester, null);
    await pumpPreview(tester, fakeMatrix(21));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.hasRunningAnimations, isTrue);

    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(reduceMotion: true);
    await tester.pump();

    expect(tester.hasRunningAnimations, isFalse);
  });

  test('os módulos vão dos três cantos para o centro', () {
    expect(formationStep(21, 3, 3), 0, reason: 'marca de cima, à esquerda');
    expect(formationStep(21, 3, 17), 0, reason: 'marca de cima, à direita');
    expect(formationStep(21, 17, 3), 0, reason: 'marca de baixo');
    expect(formationStep(21, 10, 10), 3);
    expect(formationStep(21, 20, 20), 7, reason: 'o canto sem marca');
    for (var size = 21; size <= 177; size += 4) {
      for (var row = 0; row < size; row++) {
        for (var column = 0; column < size; column++) {
          expect(formationStep(size, row, column), inInclusiveRange(0, 7));
        }
      }
    }
  });
}
