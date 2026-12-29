import 'package:app/core/result.dart';
import 'package:app/features/qr_generator/domain/qr_content.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/decoders.dart';
import '../support/results.dart';

Result<WifiContent> create({
  String ssid = 'Rede',
  WifiSecurity security = WifiSecurity.wpa,
  String password = 'senha-ficticia',
}) => WifiContent.create(ssid: ssid, security: security, password: password);

void main() {
  test('gera o texto de cada tipo de segurança', () {
    expect(ok(create()).payload, 'WIFI:T:WPA;S:Rede;P:senha-ficticia;;');
    expect(
      ok(create(security: WifiSecurity.wep, password: 'abcde')).payload,
      'WIFI:T:WEP;S:Rede;P:abcde;;',
    );
    expect(
      ok(create(security: WifiSecurity.open)).payload,
      'WIFI:T:nopass;S:Rede;;',
    );
  });

  test('escapa os caracteres especiais', () {
    final wifi = ok(create(ssid: r'a;b,c:d\e"f', password: r';,:\"1234'));

    expect(wifi.payload, r'WIFI:T:WPA;S:a\;b\,c\:d\\e\"f;P:\;\,\:\\\"1234;;');
  });

  test('ida e volta com acentos, emojis e especiais', () {
    for (final (ssid, password) in [
      (r'Café ☕; "da" Ana, 1:2\3', r'p@ss;word,:\"çã🔑'),
      (r'termina com barra\', r'\\\;;;:::'),
      (' com espaços ', '  12345678  '),
      ('"ABCD"', 'P:x;S:y;;'),
    ]) {
      final fields = decodeWifi(
        ok(create(ssid: ssid, password: password)).payload,
      );

      expect(fields, {'T': 'WPA', 'S': ssid, 'P': password});
    }
  });

  test('rede aberta descarta a senha', () {
    final wifi = ok(create(security: WifiSecurity.open, password: 'sobra'));

    expect(wifi.password, isEmpty);
    expect(wifi.payload, isNot(contains('sobra')));
  });

  test('nome vazio', () {
    expect(err(create(ssid: '')), isA<WifiNameEmpty>());
  });

  test('nome de até 32 bytes em UTF-8', () {
    ok(create(ssid: 'a' * 32));
    ok(create(ssid: 'é' * 16));
    ok(create(ssid: '🔑' * 8));
    for (final (ssid, bytes) in [
      ('a' * 33, 33),
      ('${'é' * 16}a', 33),
      ('🔑' * 9, 36),
    ]) {
      final failure = err(create(ssid: ssid)) as WifiNameTooLong;
      expect(failure.bytes, bytes);
      expect(failure.maxBytes, 32);
      expect(failure.field, QrField.wifiName);
    }
  });

  test('senha obrigatória fora de rede aberta', () {
    for (final security in [WifiSecurity.wpa, WifiSecurity.wep]) {
      final failure = err(create(security: security, password: ''));
      expect(failure, isA<WifiPasswordEmpty>());
    }
  });

  test('senha WPA de 8 a 63 bytes ou 64 hexadecimais', () {
    ok(create(password: 'a' * 8));
    ok(create(password: 'a' * 63));
    ok(create(password: 'é' * 4));
    ok(create(password: '${'é' * 31}a'));
    ok(create(password: 'aF09' * 16));

    for (final (password, bytes) in [('a' * 7, 7), ('${'é' * 3}a', 7)]) {
      final short = err(create(password: password)) as WpaPasswordTooShort;
      expect((short.bytes, short.minBytes), (bytes, 8));
    }
    for (final password in ['g' * 64, 'é' * 32]) {
      expect(err(create(password: password)), isA<WpaKeyNotHexadecimal>());
    }
    for (final (password, bytes) in [('a' * 65, 65), ('é' * 33, 66)]) {
      final long = err(create(password: password)) as WpaPasswordTooLong;
      expect((long.bytes, long.maxBytes), (bytes, 63));
    }
  });

  test('WEP não usa os limites do WPA', () {
    ok(create(security: WifiSecurity.wep, password: 'abcde'));
  });

  test('título é o nome da rede e toString não mostra a senha', () {
    final wifi = ok(create(ssid: 'Visitantes'));

    expect(wifi.title, 'Visitantes');
    expect(wifi.toString(), 'WifiContent');
    expect('${Ok(wifi)}', isNot(contains('senha-ficticia')));
  });
}
