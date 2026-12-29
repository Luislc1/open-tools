import 'dart:convert';

import 'package:app/features/pdf_tools/domain/pdf_file_name.dart';
import 'package:app/features/pdf_tools/domain/split_plan.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/results.dart';

void main() {
  test('um arquivo por intervalo', () {
    final plan = ok(SplitPlan.byRanges('1-3, 5', pageCount: 6));

    expect(plan.parts, const [PageRange(1, 3), PageRange(5, 5)]);
    expect(plan.fileNames('contrato.pdf'), [
      'contrato-01.pdf',
      'contrato-02.pdf',
    ]);
  });

  test('o número ganha os zeros que o total pedir', () {
    String first(int pages) =>
        SplitPlan.everyPage(pages).fileNames('ata').first;

    expect(first(1), 'ata-01.pdf');
    expect(first(99), 'ata-01.pdf');
    expect(first(100), 'ata-001.pdf');
  });

  test('o começo do nome é limpo antes de numerar', () {
    final plan = SplitPlan.everyPage(1);

    expect(plan.fileNames('a/b.pdf'), ['a_b-01.pdf']);
    expect(plan.fileNames(''), ['documento-01.pdf']);
  });

  test('repassa o motivo da recusa', () {
    expect(
      err(SplitPlan.byRanges('7', pageCount: 6)),
      isA<PageRangeOutsideDocument>(),
    );
  });

  test('um arquivo por página, com nomes em ordem alfabética', () {
    final plan = SplitPlan.everyPage(12);
    final names = plan.fileNames('Ata.PDF');

    expect(plan.parts, hasLength(12));
    expect(plan.parts.first, const PageRange(1, 1));
    expect(plan.parts.last, const PageRange(12, 12));
    expect(names.first, 'Ata-01.pdf');
    expect(names.last, 'Ata-12.pdf');
    expect(names, [...names]..sort());
  });

  test('diz se alguma parte deixa páginas de fora', () {
    bool removes(String input) =>
        ok(SplitPlan.byRanges(input, pageCount: 3)).removesPages;

    expect(removes('1-3'), isFalse);
    expect(removes('1-2'), isTrue);
    expect(removes('1-3, 2'), isTrue);
    expect(SplitPlan.everyPage(1).removesPages, isFalse);
    expect(SplitPlan.everyPage(2).removesPages, isTrue);
  });

  test('exige pelo menos uma página e respeita o teto', () {
    expect(() => SplitPlan.everyPage(0), throwsRangeError);
    expect(SplitPlan.everyPage(5000).parts, hasLength(5000));
    expect(() => SplitPlan.everyPage(5001), throwsRangeError);
  });

  test('não gera mais arquivos do que o documento tem páginas', () {
    expect(ok(SplitPlan.byRanges('1,1,1', pageCount: 3)).parts, hasLength(3));
    final failure = err(SplitPlan.byRanges('1,1,1,1', pageCount: 3));
    expect((failure as PageRangeTooMany).maxRanges, 3);
  });

  group('nome base', () {
    test('tira só a extensão final', () {
      expect(pdfBaseName('a.pdf.pdf'), 'a.pdf');
      expect(pdfBaseName('nota 2.5'), 'nota 2.5');
    });

    test('troca o que mudaria o caminho ou enganaria a leitura', () {
      expect(pdfBaseName(r'a/b\c:d'), 'a_b_c_d');
      for (final mark in [0x202A, 0x202E, 0x2066, 0x2069]) {
        expect(pdfBaseName('a${String.fromCharCode(mark)}b'), 'a_b');
      }
      for (final control in [0, 0x0A, 0x0D, 0x1F, 0x7F, 0x85, 0x2028]) {
        expect(pdfBaseName('a${String.fromCharCode(control)}b'), 'a b');
      }
      expect(pdfBaseName('ata.pdf\n'), 'ata');
    });

    test('tira os pontos do início', () {
      expect(pdfBaseName('.oculto.pdf'), 'oculto');
      expect(pdfBaseName('../ata'), '_ata');
      expect(pdfBaseName('. .'), 'documento');
    });

    test('acrescenta a extensão uma vez só', () {
      expect(pdfFileName('unido'), 'unido.pdf');
      expect(pdfFileName('unido.PDF'), 'unido.pdf');
    });

    test('usa "documento" quando não sobra nome', () {
      expect(pdfBaseName('.pdf'), 'documento');
      expect(pdfBaseName('  .pdf'), 'documento');
    });

    test('encurta sem cortar um caractere ao meio', () {
      expect(pdfBaseName('a' * 200), 'a' * 200);
      expect(pdfBaseName('a' * 201), 'a' * 200);
      final emojis = pdfBaseName('a${'😀' * 60}.pdf');
      expect(emojis, 'a${'😀' * 49}');
      expect(utf8.encode(emojis).length, lessThanOrEqualTo(200));
    });
  });
}
