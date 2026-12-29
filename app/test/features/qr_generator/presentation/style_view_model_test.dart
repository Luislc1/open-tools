import 'dart:async';

import 'package:app/features/qr_generator/domain/logo_picker.dart';
import 'package:app/features/qr_generator/domain/qr_style.dart';
import 'package:app/features/qr_generator/presentation/preview/appearance_actions.dart';
import 'package:app/features/qr_generator/presentation/preview/contrast_message.dart';
import 'package:app/features/qr_generator/presentation/style/qr_style_view_model.dart';
import 'package:app/l10n/app_localizations_pt.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';
import '../support/results.dart';

void main() {
  late FakeLogoPicker picker;
  setUp(() => picker = FakeLogoPicker());

  QrStyleViewModel build({
    QrStyle style = const QrStyle(),
    QrStyleTarget target = QrStyleTarget.code,
  }) => QrStyleViewModel(picker, style: style, target: target);

  test('HEX válido atualiza a cor e os canais, em qualquer formato', () {
    for (final typed in ['#1A3FD4', '1a3fd4']) {
      final model = build()..type(ColorField.hex, typed);

      expect(model.style.codeColor.hex, '#1A3FD4');
      expect(model.text(ColorField.red), '26');
      expect(model.text(ColorField.green), '63');
      expect(model.text(ColorField.blue), '212');
      expect(model.text(ColorField.hex), typed, reason: 'não mexe no campo');
      model.leave(ColorField.hex);
      expect(model.text(ColorField.hex), '#1A3FD4');
    }
  });

  test('canal válido atualiza o HEX, e o cursor também', () {
    final model = build()
      ..type(ColorField.red, '26')
      ..type(ColorField.green, '063');

    expect(model.text(ColorField.hex), '#1A3F00');
    model.slide(RgbChannel.blue, 212);
    expect(model.style.codeColor.hex, '#1A3FD4');
    expect(model.text(ColorField.blue), '212');
  });

  test('a aba Fundo muda o fundo e não o código', () {
    final model = build(target: QrStyleTarget.background)
      ..type(ColorField.hex, '#FFF4CC');

    expect(model.style.backgroundColor.hex, '#FFF4CC');
    expect(model.style.codeColor, QrColor.black);
  });

  test('HEX parcial só vira erro ao sair; impossível, na hora', () {
    final model = build();

    for (final partial in ['', '#', '#1', '#1A3F', '1A3FD']) {
      model.type(ColorField.hex, partial);
      expect(model.invalidField, isNull, reason: partial);
      expect(model.style.codeColor, QrColor.black);
    }
    model.leave(ColorField.hex);
    expect(model.invalidField, ColorField.hex);

    for (final wrong in ['#1A3FZ', 'Z', '#1A3FD4A', '##1A3F', '1A3 FD4']) {
      final other = build()..type(ColorField.hex, wrong);
      expect(other.invalidField, ColorField.hex, reason: wrong);
      expect(other.style.codeColor, QrColor.black);
    }
  });

  test('o espaço nas pontas é ignorado', () {
    final model = build()..type(ColorField.hex, ' #102030 ');
    expect(model.invalidField, isNull);
    expect(model.style.codeColor.hex, '#102030');

    model.type(ColorField.red, ' 200');
    expect(model.invalidField, isNull);
    expect(model.style.codeColor.red, 200);
    model.leave(ColorField.red);
    expect(model.text(ColorField.red), '200');
  });

  test('canal inválido não altera a cor; vazio espera a saída', () {
    for (final wrong in ['256', '300', '12a', '-1', '2 0']) {
      final model = build()..type(ColorField.green, wrong);

      expect(model.invalidField, ColorField.green, reason: wrong);
      expect(model.style.codeColor, QrColor.black);
      expect(model.text(ColorField.hex), '#000000');
    }

    final model = build()
      ..type(ColorField.red, '9')
      ..type(ColorField.red, '');
    expect(model.invalidField, isNull);
    model.leave(ColorField.red);
    expect(model.invalidField, ColorField.red);
    expect(model.text(ColorField.red), '');
    model.type(ColorField.red, '10');
    expect(model.invalidField, isNull);
    expect(model.style.codeColor.red, 10);
  });

  test('um valor válido no HEX desfaz o erro dos canais, e o contrário', () {
    final model = build()
      ..type(ColorField.red, '300')
      ..type(ColorField.hex, '#102030');
    expect(model.invalidField, isNull);
    expect(model.text(ColorField.red), '16');

    model
      ..type(ColorField.hex, 'XY')
      ..type(ColorField.blue, '40');
    expect(model.invalidField, isNull);
    expect(model.text(ColorField.hex), '#102028');
  });

  test('trocar de aba descarta o que não foi aceito', () {
    final model = build()
      ..type(ColorField.hex, 'XY')
      ..select(QrStyleTarget.background);

    expect(model.invalidField, isNull);
    expect(model.text(ColorField.hex), '#FFFFFF');
  });

  test('o contraste é cortado, nunca arredondado para cima', () {
    final l10n = AppLocalizationsPt();
    String message(double ratio) => contrastMessage(l10n, LowContrast(ratio));

    expect(message(4.49999), 'Contraste de 4,4 para 1, pode não ser lido');
    expect(message(2.99), 'Contraste de 2,9 para 1, pode não ser lido');
    expect(
      contrastMessage(l10n, const GoodContrast(4.5)),
      'Contraste de 4,5 para 1, bom para leitura',
    );
    expect(
      contrastMessage(l10n, const QrStyle().contrast),
      'Contraste de 21,0 para 1, bom para leitura',
    );
    expect(
      contrastMessage(l10n, const CodeNotDarker(3)),
      'O código precisa ser mais escuro que o fundo',
    );
  });

  test('escolhe, troca e remove o logo', () async {
    final model = build(target: QrStyleTarget.logo);

    await model.pickLogo();
    final first = model.style.logo!;
    expect(first.widthFraction, QrLogo.maxWidthFraction);
    picker.image = fakeLogoImage();
    await model.pickLogo();
    expect(identical(model.style.logo!.image, first.image), isFalse);

    model.removeLogo();
    expect(model.style.logo, isNull);
    expect(model.logo, isA<LogoIdle>());
  });

  test('cancelar mantém o logo e não é falha', () async {
    final model = build();
    await model.pickLogo();
    final logo = model.style.logo;

    picker.image = null;
    await model.pickLogo();

    expect(model.style.logo, same(logo));
    expect(model.logo, isA<LogoIdle>());
  });

  test('falhas viram estado e mantêm o logo anterior', () async {
    final model = build();
    await model.pickLogo();
    final logo = model.style.logo;

    picker.failure = const LogoPermissionDenied();
    await model.pickLogo();
    expect(model.logo, isA<LogoDenied>());

    picker.failure = const LogoUnsupportedImage();
    await model.pickLogo();
    expect(model.logo, isA<LogoRejected>());
    expect(model.style.logo, same(logo));

    picker.failure = null;
    await model.pickLogo();
    expect(model.logo, isA<LogoIdle>());
  });

  test('troca rápida abre um seletor só e ignora remover', () async {
    final model = build();
    await model.pickLogo();
    picker.gate = Completer<void>();

    final first = model.pickLogo();
    await model.pickLogo();
    model.removeLogo();

    expect(picker.calls, 2);
    expect(model.style.logo, isNotNull);
    expect(model.logo, isA<LogoPicking>());
    picker.gate!.complete();
    await first;
    expect(model.logo, isA<LogoIdle>());
  });

  test('resposta depois do dispose é ignorada', () async {
    final model = build();
    picker.gate = Completer<void>();
    final pending = model.pickLogo();
    var notified = 0;
    model.addListener(() => notified++);

    model.dispose();
    picker.gate!.complete();
    await pending;

    expect(notified, 0);
    expect(model.style.logo, isNull);
    model
      ..type(ColorField.hex, '#102030')
      ..slide(RgbChannel.red, 1)
      ..removeLogo()
      ..select(QrStyleTarget.logo);
    await model.pickLogo();
    expect(ok(QrColor.fromHex('#000000')), model.style.codeColor);
  });
}
