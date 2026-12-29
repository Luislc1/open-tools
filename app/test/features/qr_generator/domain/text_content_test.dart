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

  test('recusa vazio ou só em branco', () {
    for (final text in ['', '   ', '\n\t\r\n']) {
      final failure = err(TextContent.create(text)) as TextEmpty;
      expect(failure.field, QrField.text);
    }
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
