import '../../../core/failure.dart';
import '../../../core/result.dart';

/// Páginas seguidas, contadas a partir de 1, com as duas pontas.
final class PageRange {
  const PageRange(this.first, this.last)
    : assert(first >= 1),
      assert(last >= first);

  final int first;
  final int last;

  int get length => last - first + 1;

  @override
  bool operator ==(Object other) =>
      other is PageRange && other.first == first && other.last == last;

  @override
  int get hashCode => Object.hash(first, last);

  @override
  String toString() => first == last ? '$first' : '$first-$last';
}

/// Motivo de os intervalos digitados terem sido recusados.
sealed class PageRangeFailure extends Failure {
  const PageRangeFailure();
}

final class PageRangeEmpty extends PageRangeFailure {
  const PageRangeEmpty();
}

/// Um trecho não é um número nem `início-fim`.
final class PageRangeBadFormat extends PageRangeFailure {
  const PageRangeBadFormat(this.part);

  /// O trecho entre vírgulas, sem os espaços das pontas.
  final String part;
}

/// Há uma página 0 ou maior que o total do documento.
final class PageRangeOutsideDocument extends PageRangeFailure {
  const PageRangeOutsideDocument(this.part, {required this.pageCount});

  final String part;
  final int pageCount;
}

/// O início é maior que o fim, como em `5-2`.
final class PageRangeInverted extends PageRangeFailure {
  const PageRangeInverted(this.part);

  final String part;
}

/// Há mais intervalos do que o documento tem páginas, e cada um viraria um
/// arquivo.
final class PageRangeTooMany extends PageRangeFailure {
  const PageRangeTooMany({required this.maxRanges});

  final int maxRanges;
}

/// O teclado ou o texto colado podem trazer travessão curto (U+2013) ou sinal
/// de menos (U+2212) no lugar do hífen.
final _range = RegExp(r'^([0-9]+)(?:\s*[-\u2013\u2212]\s*([0-9]+))?$');

/// Lê textos como `1-3, 5`. Os intervalos ficam na ordem digitada e podem se
/// repetir ou se cruzar. Trechos vazios, como o de uma vírgula sobrando, são
/// ignorados; sem nenhum trecho, o campo está vazio. Devolve o motivo do
/// primeiro trecho errado, como [PageRangeFailure].
Result<List<PageRange>> parsePageRanges(
  String input, {
  required int pageCount,
}) {
  final parts = input
      .split(',')
      .map((part) => part.trim())
      .where((part) => part.isNotEmpty);
  if (parts.isEmpty) return const Err(PageRangeEmpty());
  final ranges = <PageRange>[];
  for (final part in parts) {
    final match = _range.firstMatch(part);
    if (match == null) return Err(PageRangeBadFormat(part));
    // `tryParse` falha em números grandes demais, que também estão fora.
    final first = int.tryParse(match[1]!);
    final last = match[2] == null ? first : int.tryParse(match[2]!);
    bool outside(int? page) => page == null || page < 1 || page > pageCount;
    if (outside(first) || outside(last)) {
      return Err(PageRangeOutsideDocument(part, pageCount: pageCount));
    }
    if (first! > last!) return Err(PageRangeInverted(part));
    ranges.add(PageRange(first, last));
  }
  return Ok(List.unmodifiable(ranges));
}
