import 'package:app/features/qr_generator/domain/qr_style.dart';
import 'package:app/features/qr_generator/presentation/form/qr_form_values.dart';
import 'package:app/features/qr_generator/presentation/form/qr_form_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';
import '../support/results.dart';
import 'support.dart';

void main() {
  group('o que é coberto em segundo plano', () {
    QrFormViewModel build() {
      final model = QrFormViewModel(FakeQrEncoder(), FakeQrAppearanceCheck());
      addTearDown(model.dispose);
      return model;
    }

    test('a senha do Wi-Fi digitada antes do nome', () {
      final model = build()..selectType(QrFormType.wifi);
      expect(model.sensitive, isFalse);

      model.edit(QrInput.password, 'senha da padaria');

      expect(model.result, isNull);
      expect(model.sensitive, isTrue);
    });

    test('a rede escrita em um contato ainda recusado', () {
      for (final input in [QrInput.contactName, QrInput.phone, QrInput.email]) {
        final model = build()..selectType(QrFormType.contact);

        model.edit(input, 'WIFI:S:Padaria;P:senha da padaria;;');

        expect(model.result, isNull);
        expect(model.sensitive, isTrue, reason: input.name);
      }
    });
  });

  testWidgets('o aviso do logo some quando a pessoa escolhe outro', (
    tester,
  ) async {
    await pumpForm(
      tester,
      FakeQrEncoder(),
      logoMissing: true,
      onCustomize: (_, style, _) async =>
          style.withLogo(ok(QrLogo.create(fakeLogoImage()))),
    );
    final notice = find.textContaining('carregar o logo');
    expect(notice, findsOneWidget);

    await tester.ensureVisible(find.text('Código'));
    await tester.tap(find.text('Código'));
    await tester.pumpAndSettle();

    expect(notice, findsNothing);
  });
}
