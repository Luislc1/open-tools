import 'dart:typed_data';

import 'package:app/features/qr_generator/domain/history_repository.dart';
import 'package:app/features/qr_generator/domain/logo_picker.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/decoders.dart';
import '../support/results.dart';

void main() {
  test('link com porta, IPv6, acento, percent-encoding e maiúsculas', () {
    for (final (typed, payload) in [
      ('exemplo.com:8443/a?b=1#c', 'https://exemplo.com:8443/a?b=1#c'),
      ('http://[2001:db8::1]:8080/x', 'http://[2001:db8::1]:8080/x'),
      ('café.com.br/ação', 'https://café.com.br/ação'),
      ('https://exemplo.com/a%20b?x=%26', 'https://exemplo.com/a%20b?x=%26'),
      ('HTTPS://WWW.EXEMPLO.COM/A', 'HTTPS://WWW.EXEMPLO.COM/A'),
    ]) {
      expect(ok(LinkContent.create(typed)).payload, payload);
    }
  });

  test('texto com emoji composto e quebras de linha fica idêntico', () {
    const text = '\n  Ação 👨‍👩‍👧‍👦 🇧🇷 👍🏽\r\n\nfim\t ';
    final content = ok(TextContent.create(text));

    expect(content.payload, text);
    expect(content.title, 'Ação 👨‍👩‍👧‍👦 🇧🇷 👍🏽');
  });

  test('vCard com especiais, quebra de linha e só um meio de contato', () {
    final card = decodeVCard(
      ok(
        ContactContent.create(
          name: 'Ana;, \\n\r\nSouza\rLima',
          email: 'ana@exemplo.com',
        ),
      ).payload,
    );

    expect(card['FN'], ['Ana;, \\n\nSouza\nLima']);
    expect(card['N'], ['', 'Ana;, \\n\nSouza\nLima', '', '', '']);
    expect(card.containsKey('TEL'), isFalse);
  });

  test('toString de falhas e do histórico não mostra dados', () {
    final wifi = ok(
      WifiContent.create(
        ssid: 'Rede',
        security: WifiSecurity.wpa,
        password: 'SEGREDO-123',
      ),
    );
    final contact = ok(
      ContactContent.create(
        name: 'SEGREDO',
        phone: '98765',
        email: 'segredo@exemplo.com',
      ),
    );
    final entry = HistoryEntry(
      id: '1',
      createdAt: DateTime.utc(2026),
      content: HistoryContent.from(contact)!,
      style: const QrStyle(),
    );
    final printed = [
      wifi,
      contact,
      HistoryContent.from(wifi),
      entry,
      err(ContactContent.create(name: 'SEGREDO', phone: 'SEGREDO')),
      err(
        WifiContent.create(
          ssid: 'Rede',
          security: WifiSecurity.wpa,
          password: 'SEGREDO',
        ),
      ),
    ].join(' ');

    expect(printed, isNot(contains('SEGREDO')));
    expect(printed, isNot(contains('segredo')));
    expect(printed, isNot(contains('98765')));
  });

  test('o logo não muda por fora', () {
    final source = Uint8List.fromList([1, 2, 3]);
    final image = LogoImage(bytes: source, format: LogoFormat.png);
    source[0] = 9;

    expect(image.bytes, [1, 2, 3]);
    expect(() => image.bytes[0] = 9, throwsUnsupportedError);
    expect(
      () => image.bytes.buffer.asUint8List()[0] = 9,
      throwsUnsupportedError,
    );
    for (final width in [double.nan, double.infinity, -0.1, 0.2500001]) {
      expect(
        err(QrLogo.create(image, widthFraction: width)),
        isA<InvalidLogoWidth>(),
      );
    }
    expect(const LogoPickCancelled(), isA<LogoPick>());
  });
}
