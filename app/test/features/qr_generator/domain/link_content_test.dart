import 'package:app/features/qr_generator/domain/qr_content.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/results.dart';

void main() {
  const accepted = {
    'exemplo.com': 'https://exemplo.com',
    'www.exemplo.com.br/a': 'https://www.exemplo.com.br/a',
    'http://exemplo.com': 'http://exemplo.com',
    'HTTPS://Exemplo.COM/Caminho': 'HTTPS://Exemplo.COM/Caminho',
    'exemplo.com:8080/x': 'https://exemplo.com:8080/x',
    'https://a.co/p%20q?x=1&y=ç,;#fim:2': 'https://a.co/p%20q?x=1&y=ç,;#fim:2',
    'açaí.com.br/café?sabor=maçã#топ':
        'https://açaí.com.br/café?sabor=maçã#топ',
    'xn--aa-ida.com': 'https://xn--aa-ida.com',
    'пример.рф': 'https://пример.рф',
    'exemplo.com.': 'https://exemplo.com.',
    '192.168.0.1': 'https://192.168.0.1',
    'http://[::1]:80/a': 'http://[::1]:80/a',
    'https://usuario@exemplo.com': 'https://usuario@exemplo.com',
    'exemplo.com/@perfil': 'https://exemplo.com/@perfil',
    '  exemplo.com\n': 'https://exemplo.com',
  };
  for (final MapEntry(key: input, value: address) in accepted.entries) {
    test('aceita "$input"', () {
      final link = ok(LinkContent.create(input));
      expect(link.address, address);
      expect(link.payload, address);
      // Recriar a partir do que foi gravado não muda nada.
      expect(ok(LinkContent.create(link.payload)).address, address);
    });
  }

  test('recusa vazio', () {
    expect(err(LinkContent.create('')), isA<LinkEmpty>());
    expect(err(LinkContent.create('  \n ')), isA<LinkEmpty>());
  });

  test('recusa espaço e diz o que vem antes dele', () {
    for (final (input, before) in [
      ('open tools.com', 'open'),
      ('https://open tools.com', 'open'),
      ('exemplo.com/meu arquivo', 'exemplo.com/meu'),
      ('exemplo.com/a\tb', 'exemplo.com/a'),
    ]) {
      final failure = err(LinkContent.create(input)) as LinkHasSpace;
      expect(failure.textBeforeSpace, before);
      expect(failure.field, QrField.linkAddress);
    }
  });

  test('recusa outros esquemas', () {
    for (final (input, scheme) in [
      ('ftp://exemplo.com', 'ftp'),
      ('MAILTO:ana@exemplo.com', 'mailto'),
      ('javascript:alert(1)', 'javascript'),
      ('file:///etc/hosts', 'file'),
    ]) {
      final failure = err(LinkContent.create(input)) as LinkUnsupportedScheme;
      expect(failure.scheme, scheme);
    }
  });

  for (final input in [
    'exemplo',
    'localhost',
    'http://',
    'https:exemplo.com',
    '//exemplo.com',
    '.com',
    'exemplo..com',
    '-exemplo.com',
    'exemplo-.com',
    'exemplo.c',
    'exemplo.123',
    '256.1.1.1',
    '1.2.3',
    'exemplo.com:65536',
    'http://[nada]',
    'ana@exemplo.com',
    r'exemplo\.com',
    '${'a' * 64}.com',
  ]) {
    test('recusa sem domínio plausível: "$input"', () {
      expect(err(LinkContent.create(input)), isA<LinkInvalidDomain>());
    });
  }

  test('aceita nos limites de rótulo e porta', () {
    ok(LinkContent.create('${'a' * 63}.com'));
    ok(LinkContent.create('exemplo.com:65535'));
  });

  test('título sem esquema e sem www', () {
    String title(String input) => ok(LinkContent.create(input)).title;

    expect(title('https://www.exemplo.com/a'), 'exemplo.com/a');
    expect(title('HTTP://WWW.exemplo.com'), 'exemplo.com');
    expect(
      title('github.com/Luislc1/open-tools'),
      'github.com/Luislc1/open-tools',
    );
  });

  test('toString não mostra o endereço', () {
    expect(ok(LinkContent.create('segredo.com')).toString(), 'LinkContent');
  });
}
