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
    'intranet.exemplo.com:8080': 'https://intranet.exemplo.com:8080',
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
      ('tel:12345', 'tel'),
      ('sms:190', 'sms'),
      ('tel:+55.11', 'tel'),
      ('ftp://ana@exemplo.com', 'ftp'),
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
    'exemplo.com:',
    'exemplo.com:abc',
    'https://exemplo.com:abc',
    'localhost:8080',
    r'https://evil.com\@banco.com.br',
    r'http://exemplo.com\@mal.com',
    r'https://evil.com\.banco.com.br/a',
    r'evil.com\?x',
    r'evil.com\#x',
    r'exemplo\.com',
    '${'a' * 64}.com',
  ]) {
    test('recusa sem domínio plausível: "$input"', () {
      expect(err(LinkContent.create(input)), isA<LinkInvalidDomain>());
    });
  }

  for (final input in [
    '010.1.1.1',
    '192.168.0.01',
    '00.0.0.0',
    '0x7f.0x1',
    '0X7F.0X1',
    'exemplo.0x1f',
    'exemplo\u3164.com',
    '\u3164.com',
    'exemplo\uFE0F.com',
    'exemplo\u034F.com',
    'exemplo\u{E0100}.com',
    '\uFF45xemplo.com',
    'exemplo\u2460.com',
  ]) {
    test('recusa o que o navegador lê de outro jeito: "$input"', () {
      expect(err(LinkContent.create(input)), isA<LinkInvalidDomain>());
    });
  }

  test('aceita IP com zeros sozinhos e domínios com acento', () {
    for (final input in ['192.168.0.1', '0.0.0.0', 'café.com.br', 'x0.0xy']) {
      ok(LinkContent.create(input));
    }
  });

  test('aceita nos limites de rótulo e porta', () {
    ok(LinkContent.create('${'a' * 63}.com'));
    ok(LinkContent.create('exemplo.com:65535'));
  });

  test('recusa usuário e senha antes do domínio', () {
    for (final input in [
      'ana@exemplo.com',
      'https://usuario@exemplo.com',
      'https://usuario:senha@exemplo.com/a',
      'usuario:senha@exemplo.com',
      'ana.lima:senha@exemplo.com',
      'https://banco.com.br@mal.com',
    ]) {
      final failure = err(LinkContent.create(input));
      expect(failure, isA<LinkHasUserInfo>(), reason: input);
    }
    ok(LinkContent.create('exemplo.com/a@b?c=@#@'));
  });

  test('recusa caracteres de controle, invisíveis e de direção', () {
    for (final code in [
      0x00, 0x1F, 0x7F, 0x80, 0x85, 0x9F, 0x200B, 0x200E, 0x200F, //
      0x202A, 0x202E, 0x2060, 0x2066, 0x2069, 0xFEFF,
    ]) {
      final hidden = String.fromCharCode(code);
      for (final input in [
        'exemplo.com/a${hidden}b',
        '${hidden}exemplo.com',
        'exemplo.com$hidden',
      ]) {
        final failure = err(LinkContent.create(input));
        expect(failure, isA<LinkHasHiddenCharacter>(), reason: 'U+$code');
      }
    }
  });

  test('mantém U+200C e U+200D no caminho', () {
    const input = 'https://exemplo.com/a\u200Cb\u200Dc';

    expect(ok(LinkContent.create(input)).address, input);
  });

  test('expõe o domínio real', () {
    for (final (input, host) in [
      ('exemplo.com', 'exemplo.com'),
      ('HTTP://WWW.Exemplo.com:8080/a.b?c=outro.com', 'WWW.Exemplo.com'),
      ('https://açaí.com.br#mal.com', 'açaí.com.br'),
      ('192.168.0.1:80', '192.168.0.1'),
      ('http://[::1]:80/a', '[::1]'),
    ]) {
      expect(ok(LinkContent.create(input)).host, host);
    }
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
