import 'package:app/features/pdf_tools/domain/page_ranges.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/results.dart';

void main() {
  List<PageRange> parse(String input, [int pageCount = 10]) =>
      ok(parsePageRanges(input, pageCount: pageCount));

  T failure<T extends PageRangeFailure>(String input, [int pageCount = 10]) {
    final result = err(parsePageRanges(input, pageCount: pageCount));
    expect(result, isA<T>(), reason: input);
    return result as T;
  }

  test('lê intervalos e páginas soltas na ordem digitada', () {
    expect(parse('1-3, 5'), const [PageRange(1, 3), PageRange(5, 5)]);
    expect(parse(' 7 ,2 - 4 '), const [PageRange(7, 7), PageRange(2, 4)]);
  });

  test('aceita travessão curto e sinal de menos como hífen', () {
    expect(parse('1\u20133, 5 \u2212 6'), const [
      PageRange(1, 3),
      PageRange(5, 6),
    ]);
    failure<PageRangeBadFormat>('1\u20143');
  });

  test('a lista devolvida não pode ser alterada', () {
    expect(() => parse('1-3').clear(), throwsUnsupportedError);
  });

  test('aceita os limites do documento e um intervalo de uma página', () {
    expect(parse('1-10'), const [PageRange(1, 10)]);
    expect(parse('10'), const [PageRange(10, 10)]);
    expect(parse('4-4'), const [PageRange(4, 4)]);
    expect(parse('1', 1), const [PageRange(1, 1)]);
  });

  test('aceita intervalos que se repetem ou se cruzam', () {
    expect(parse('1-3, 2, 2'), hasLength(3));
  });

  test('recusa o campo vazio', () {
    failure<PageRangeEmpty>('');
    failure<PageRangeEmpty>('   ');
    failure<PageRangeEmpty>(',');
    failure<PageRangeEmpty>(' , , ');
  });

  test('ignora vírgulas sobrando', () {
    expect(parse('1-3,'), const [PageRange(1, 3)]);
    expect(parse(',1,, 3 , '), const [PageRange(1, 1), PageRange(3, 3)]);
  });

  test('recusa o formato errado e diz qual trecho', () {
    for (final input in ['a', '1-', '-3', '1--3', '1-2-3', '1.5', '1;2']) {
      expect(failure<PageRangeBadFormat>(input).part, input);
    }
    expect(failure<PageRangeBadFormat>('1, 2 3').part, '2 3');
  });

  test('recusa a página zero e a que passa do fim', () {
    for (final input in ['0', '11', '0-3', '8-11', '99999999999999999999']) {
      final result = failure<PageRangeOutsideDocument>(input);
      expect(result.part, input);
      expect(result.pageCount, 10);
    }
  });

  test('recusa o intervalo invertido', () {
    expect(failure<PageRangeInverted>('1, 5-2').part, '5-2');
  });

  test('um trecho errado recusa tudo, com o motivo do primeiro', () {
    expect(failure<PageRangeInverted>('1, 3-2, x').part, '3-2');
  });

  test('escreve o intervalo como foi digitado', () {
    expect(parse('1-3, 5').join(', '), '1-3, 5');
    expect(const PageRange(2, 4).length, 3);
  });
}
