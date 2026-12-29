// "Reduzir Movimento" do iOS e "Remover animações" do Android.
import 'package:app/shared/widgets/primary_button.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump_app.dart';

const _button = PrimaryButton(label: 'Preparando', busy: true, onPressed: null);

void main() {
  for (final (name, features) in [
    (
      'Remover animações',
      const FakeAccessibilityFeatures(disableAnimations: true),
    ),
    ('Reduzir Movimento', const FakeAccessibilityFeatures(reduceMotion: true)),
  ]) {
    testWidgets('o progresso fica parado com $name', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = features;
      addTearDown(tester.platformDispatcher.clearAllTestValues);

      await pumpThemed(tester, _button);
      await tester.pump(const Duration(milliseconds: 250));

      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('o progresso reage a $name com o app aberto', (tester) async {
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await pumpThemed(tester, _button);
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.hasRunningAnimations, isTrue);

      tester.platformDispatcher.accessibilityFeaturesTestValue = features;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.hasRunningAnimations, isFalse);

      tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.hasRunningAnimations, isTrue);
    });
  }
}
