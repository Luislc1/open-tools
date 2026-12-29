import 'dart:typed_data';

import 'package:app/features/qr_generator/domain/qr_style.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';
import '../support/results.dart';

QrColor hex(String value) => ok(QrColor.fromHex(value));

void main() {
  group('cor', () {
    test('lê HEX com ou sem # em qualquer caixa', () {
      for (final input in ['#1A3FD4', '1a3fd4', '#1a3Fd4']) {
        final color = hex(input);
        expect(color.hex, '#1A3FD4');
        expect((color.red, color.green, color.blue), (26, 63, 212));
        expect(color.rgb, '26, 63, 212');
        expect(color.value, 0x1A3FD4);
      }
      expect(hex('000001').hex, '#000001');
    });

    test('recusa HEX inválido sem corrigir', () {
      for (final input in [
        '',
        '#',
        '#12345',
        '#1234567',
        '#FFF',
        '##123456',
        ' #123456',
        '12345G',
      ]) {
        expect(err(QrColor.fromHex(input)), isA<InvalidHexColor>());
      }
    });

    test('lê os canais nos limites', () {
      expect(ok(QrColor.parseRgb('0', '0', '0')), QrColor.black);
      expect(ok(QrColor.parseRgb('255', '255', '255')), QrColor.white);
      expect(ok(QrColor.parseRgb('007', '10', '9')).rgb, '7, 10, 9');
    });

    test('recusa canal inválido e diz qual', () {
      for (final value in ['', '256', '-1', 'a', '1.5', ' 1', '1000', '+1']) {
        for (final channel in RgbChannel.values) {
          final input = ['1', '2', '3']..[channel.index] = value;
          final failure = err(
            QrColor.parseRgb(input[0], input[1], input[2]),
          ) as InvalidRgbChannel;
          expect(failure.channel, channel, reason: '"$value"');
        }
      }
      expect(err(QrColor.fromRgb(0, 0, 256)), isA<InvalidRgbChannel>());
    });
  });

  group('contraste', () {
    ContrastAssessment assess(String code, String background) => QrStyle(
      codeColor: hex(code),
      backgroundColor: hex(background),
    ).contrast;

    test('preto no branco é 21', () {
      final result = const QrStyle().contrast;
      expect(result, isA<GoodContrast>());
      expect(result.ratio, closeTo(21, 0.001));
    });

    test('separa em 4,5', () {
      final good = assess('#767676', '#FFFFFF');
      expect(good, isA<GoodContrast>());
      expect(good.ratio, closeTo(4.54, 0.01));
      final low = assess('#777777', '#FFFFFF');
      expect(low, isA<LowContrast>());
      expect(low.ratio, closeTo(4.48, 0.01));
    });

    test('código igual ou mais claro que o fundo', () {
      final same = assess('#123456', '#123456');
      expect(same, isA<CodeNotDarker>());
      expect(same.ratio, closeTo(1, 0.001));
      final inverted = assess('#FFFFFF', '#000000');
      expect(inverted, isA<CodeNotDarker>());
      expect(inverted.ratio, closeTo(21, 0.001));
    });
  });

  group('logo', () {
    test('até 25% da largura', () {
      expect(ok(QrLogo.create(fakeLogoImage())).widthFraction, 0.25);
      ok(QrLogo.create(fakeLogoImage(), widthFraction: 0.01));
      for (final width in [0.2501, 0.0, -0.1, double.nan]) {
        expect(
          err(QrLogo.create(fakeLogoImage(), widthFraction: width)),
          isA<InvalidLogoWidth>(),
        );
      }
    });

    test('a imagem não muda depois de criada', () {
      final source = Uint8List.fromList([1, 2]);
      final image = LogoImage(bytes: source, format: LogoFormat.jpeg);
      source[0] = 9;

      expect(image.bytes, [1, 2]);
      expect(() => image.bytes[0] = 9, throwsUnsupportedError);
    });

    test('trocar cor mantém o logo e withLogo(null) remove', () {
      final logo = ok(QrLogo.create(fakeLogoImage()));
      final style = const QrStyle()
          .withLogo(logo)
          .withColors(code: hex('#111111'));

      expect(style.logo, logo);
      expect(style.backgroundColor, QrColor.white);
      expect(style.withLogo(null).logo, isNull);
      expect(style.withLogo(null).codeColor.hex, '#111111');
    });
  });
}
