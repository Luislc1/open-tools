import 'package:app/features/qr_generator/domain/qr_content.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/results.dart';

void main() {
  test('preserva acentos, emojis, quebras de linha e espaços', () {
    const text = '  Olá, ção! 👩‍👩‍👧 🇧🇷\r\n"a;b:c\\d"\n\tfim  ';
    final content = ok(TextContent.create(text));

    expect(content.text, text);
    expect(content.payload, text);
  });

  test('recusa vazio, só em branco ou só invisíveis', () {
    for (final text in [
      '',
      '   ',
      '\n\t\r\n',
      '\u200B\u200C\u200D\u2060\uFEFF',
      ' \u0085\u00AD\u202E\u3164\u2800 ',
    ]) {
      final failure = err(TextContent.create(text)) as TextEmpty;
      expect(failure.field, QrField.text);
    }
  });

  test('invisíveis junto de texto visível são preservados', () {
    const text = '\u200B\n\u200Eoi 👨‍👩‍👧';
    final content = ok(TextContent.create(text));

    expect(content.text, text);
    expect(content.title, '\u200Eoi 👨‍👩‍👧');
  });

  test('título é a primeira linha com conteúdo', () {
    String title(String text) => ok(TextContent.create(text)).title;

    expect(title('Volto às 14h'), 'Volto às 14h');
    expect(title('\n\n  Pedido 42 🍕 \r\npronto'), 'Pedido 42 🍕');
  });

  test('toString não mostra o texto', () {
    expect(ok(TextContent.create('segredo')).toString(), 'TextContent');
  });
}
