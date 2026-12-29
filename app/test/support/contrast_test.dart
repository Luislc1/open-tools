import 'package:app/shared/theme/tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'contrast.dart';
import 'pump_app.dart';

/// A conferência de contraste precisa reprovar o que é fraco.
void main() {
  setUpAll(loadAppFont);

  const weak = Color(0xFFA0A0A0);
  final ink = AppColors.light.ink;

  Future<Evaluation> evaluate(WidgetTester tester, Widget child) async {
    useScreen(tester);
    await pumpThemed(tester, child);
    return appliedContrast.evaluate(tester);
  }

  Widget text(Color color) => Text('Código', style: TextStyle(color: color));

  testWidgets('aprova a tinta sobre o fundo', (tester) async {
    expect((await evaluate(tester, text(ink))).passed, isTrue);
  });

  testWidgets('reprova letra fraca', (tester) async {
    final result = await evaluate(tester, text(weak));
    expect(result.passed, isFalse);
    expect(result.reason, contains('"Código"'));
  });

  testWidgets('reprova letra forte sobre fundo escuro', (tester) async {
    final result = await evaluate(
      tester,
      ColoredBox(color: ink, child: text(const Color(0xFF444444))),
    );
    expect(result.passed, isFalse);
  });

  testWidgets('reprova letra apagada por opacidade', (tester) async {
    final result = await evaluate(
      tester,
      Opacity(opacity: 0.3, child: text(ink)),
    );
    expect(result.passed, isFalse);
  });

  testWidgets('reprova valor fraco em um campo', (tester) async {
    final controller = TextEditingController(text: 'Casa');
    addTearDown(controller.dispose);
    final result = await evaluate(
      tester,
      TextField(
        controller: controller,
        style: const TextStyle(color: weak),
      ),
    );
    expect(result.passed, isFalse);
    expect(result.reason, contains('"Casa"'));
  });

  testWidgets('sem texto para conferir, não passa', (tester) async {
    expect((await evaluate(tester, const SizedBox())).passed, isFalse);
  });
}
