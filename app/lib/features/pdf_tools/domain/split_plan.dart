import 'dart:math';

import '../../../core/result.dart';
import 'page_ranges.dart';
import 'pdf_file_name.dart';
import 'pdf_source.dart';

export 'page_ranges.dart';

/// Como dividir um PDF: um arquivo para cada item de [parts]. Nunca há mais
/// arquivos do que páginas, o que limita também os intervalos repetidos.
final class SplitPlan {
  const SplitPlan._(this.parts, this.pageCount);

  /// [input] como `1-3, 5`. Falhas: [PageRangeFailure].
  static Result<SplitPlan> byRanges(String input, {required int pageCount}) =>
      switch (parsePageRanges(input, pageCount: pageCount)) {
        Ok(:final value) when value.length > pageCount => Err(
          PageRangeTooMany(maxRanges: pageCount),
        ),
        Ok(:final value) => Ok(SplitPlan._(value, pageCount)),
        Err(:final failure) => Err(failure),
      };

  /// Um arquivo por página.
  factory SplitPlan.everyPage(int pageCount) {
    RangeError.checkValueInInterval(
      pageCount,
      1,
      PdfSource.maxPageCount,
      'pageCount',
    );
    return SplitPlan._(
      List.unmodifiable([
        for (var page = 1; page <= pageCount; page++) PageRange(page, page),
      ]),
      pageCount,
    );
  }

  final List<PageRange> parts;

  /// Total de páginas do documento de origem.
  final int pageCount;

  /// Se algum arquivo gerado deixa páginas de fora.
  bool get removesPages => parts.any((part) => part.length < pageCount);

  /// Um nome para cada item de [parts], na mesma ordem, no formato
  /// `<começo>-01.pdf`. [start] é o começo do nome, que passa por
  /// [pdfBaseName]. O número tem pelo menos dois algarismos, ou quantos o total
  /// de arquivos pedir, para a ordem alfabética ser a mesma.
  List<String> fileNames(String start) {
    final base = pdfBaseName(start);
    final width = max(2, '${parts.length}'.length);
    return [
      for (var i = 1; i <= parts.length; i++)
        '$base-${'$i'.padLeft(width, '0')}.pdf',
    ];
  }
}
