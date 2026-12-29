import 'package:app/core/result.dart';
import 'package:app/features/qr_generator/domain/qr_content.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/decoders.dart';
import '../support/results.dart';

Result<ContactContent> create({
  String name = 'Ana Lima',
  String phone = '',
  String email = '',
}) => ContactContent.create(name: name, phone: phone, email: email);

void main() {
  test('gera vCard 3.0 com CRLF', () {
    final contact = ok(
      create(phone: '+55 11 90000-0000', email: 'ana@exemplo.com'),
    );

    expect(
      contact.payload,
      'BEGIN:VCARD\r\nVERSION:3.0\r\nN:;Ana Lima;;;\r\nFN:Ana Lima\r\n'
      'TEL:+55 11 90000-0000\r\nEMAIL:ana@exemplo.com\r\nEND:VCARD\r\n',
    );
  });

  test('omite o que não foi informado', () {
    expect(ok(create(phone: '190')).payload, isNot(contains('EMAIL')));
    expect(ok(create(email: 'a@b.co')).payload, isNot(contains('TEL')));
  });

  test('escapa barra, ponto e vírgula, vírgula e quebra de linha', () {
    final contact = ok(create(name: 'a\\b;c,d\r\ne\nf\rg', phone: '190'));

    expect(contact.payload, contains('FN:a\\\\b\\;c\\,d\\ne\\nf\\ng\r\n'));
  });

  test('outros separadores de linha no nome viram espaço', () {
    final contact = ok(
      create(name: 'a\u0085b\u2028c\u2029d\u000Be\u000Cf', phone: '190'),
    );

    expect(decodeVCard(contact.payload)['FN'], ['a b c d e f']);
    expect(contact.title, 'a b c d e f');
  });

  test('nome só com invisíveis conta como vazio', () {
    for (final name in ['\u200B', ' \u202E\u2060 ', '\u3164']) {
      expect(err(create(name: name, phone: '190')), isA<ContactNameEmpty>());
    }
  });

  test('ida e volta com acentos, emojis e especiais', () {
    for (final name in [
      'João D\'Ávila 🎉',
      r'Silva; Ana, "Aninha" \ n:1',
      r'barra no fim\',
      'duas\nlinhas',
      r'literal \n',
    ]) {
      final card = decodeVCard(
        ok(
          create(
            name: name,
            phone: '(11) 90000-0000',
            email: "o'neil+qr@exemplo.com.br",
          ),
        ).payload,
      );

      expect(card['FN'], [name]);
      expect(card['N'], ['', name, '', '', '']);
      expect(card['TEL'], ['(11) 90000-0000']);
      expect(card['EMAIL'], ["o'neil+qr@exemplo.com.br"]);
    }
  });

  test('exige nome e ao menos telefone ou e-mail', () {
    expect(err(create(name: '  ', phone: '190')), isA<ContactNameEmpty>());
    final failure = err(create()) as ContactWithoutPhoneOrEmail;
    expect(failure.field, QrField.contactPhoneOrEmail);
  });

  for (final phone in [
    '190',
    '0800 123 4567',
    '+55 (11) 90000-0000',
    '11.90000.0000',
    '+1–202–555–0100',
    '*144#',
    '(11) 3000-0000 ramal 12',
    '+44 20 7946 0000 ext. 5',
    '\u202A+55 11 90000-0000\u202C',
    '1' * 20,
  ]) {
    test('aceita o telefone "$phone"', () {
      ok(create(phone: phone));
    });
  }

  for (final phone in [
    '12',
    '1' * 21,
    'telefone',
    '11 9000a-0000',
    '55+11',
    '123\n456',
    '()-.',
  ]) {
    test('recusa o telefone "$phone"', () {
      expect(err(create(phone: phone)), isA<ContactInvalidPhone>());
    });
  }

  for (final email in [
    'a@b.co',
    'ana.lima+tag@sub.exemplo.com.br',
    'joão@açaí.com.br',
    'a_b-c%d@exemplo.museum',
    'ponto.@exemplo.com',
  ]) {
    test('aceita o e-mail "$email"', () {
      ok(create(email: email));
    });
  }

  for (final email in [
    'ana',
    'ana@',
    '@exemplo.com',
    'ana@exemplo',
    'ana @exemplo.com',
    'a@b@exemplo.com',
    'ana@exemplo.com;x',
    'a\u0085b@exemplo.com',
    'ana@exem\u0085plo.com',
  ]) {
    test('recusa o e-mail "$email"', () {
      expect(err(create(email: email)), isA<ContactInvalidEmail>());
    });
  }

  test('título é o nome em uma linha e toString não mostra dados', () {
    final contact = ok(create(name: ' Ana\nLima ', phone: '190'));

    expect(contact.title, 'Ana Lima');
    expect(contact.toString(), 'ContactContent');
  });
}
