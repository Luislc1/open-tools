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
      'contrato-1.pdf',
      'contrato-2.pdf',
    ]);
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

  test('exige pelo menos uma página', () {
    expect(() => SplitPlan.everyPage(0), throwsRangeError);
  });

  group('nome base', () {
    test('tira só a extensão final', () {
      expect(pdfBaseName('a.pdf.pdf'), 'a.pdf');
      expect(pdfBaseName('nota 2.5'), 'nota 2.5');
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
