import '../../../core/failure.dart';
import '../../../core/result.dart';

sealed class PagePlanFailure extends Failure {
  const PagePlanFailure();
}

/// O PDF precisa ficar com pelo menos uma página.
final class CannotRemoveAllPages extends PagePlanFailure {
  const CannotRemoveAllPages();
}

final class NoPageSelected extends PagePlanFailure {
  const NoPageSelected();
}

/// Uma página do resultado.
final class PlannedPage {
  const PlannedPage(this.number, {this.quarterTurns = 0})
    : assert(number >= 1),
      assert(quarterTurns >= 0 && quarterTurns < 4);

  /// Número no documento de origem, a partir de 1. Identifica a página.
  final int number;

  /// Giros de 90 graus no sentido horário, somados à rotação que a página já
  /// tem no arquivo.
  final int quarterTurns;

  int get degrees => quarterTurns * 90;

  @override
  bool operator ==(Object other) =>
      other is PlannedPage &&
      other.number == number &&
      other.quarterTurns == quarterTurns;

  @override
  int get hashCode => Object.hash(number, quarterTurns);
}

/// As páginas que o PDF gerado vai ter, na ordem da tela.
///
/// É imutável: cada operação devolve outro plano, que guarda o anterior para
/// desfazer. O que não muda nada devolve o mesmo plano. As posições contam a
/// partir de 0 dentro de [pages]; fora disso é erro de programação.
final class PagePlan {
  /// O documento como está, com [sourcePageCount] páginas.
  factory PagePlan(int sourcePageCount) {
    if (sourcePageCount < 1) {
      throw RangeError.value(
        sourcePageCount,
        'sourcePageCount',
        'deve ser 1 ou mais',
      );
    }
    return PagePlan._(
      sourcePageCount,
      List.unmodifiable([
        for (var i = 1; i <= sourcePageCount; i++) PlannedPage(i),
      ]),
      null,
    );
  }

  const PagePlan._(this.sourcePageCount, this.pages, this._previous);

  final int sourcePageCount;

  /// Nunca é vazia.
  final List<PlannedPage> pages;

  final PagePlan? _previous;

  bool get canUndo => _previous != null;

  /// Se alguma página do documento ficou de fora.
  bool get removesPages => pages.length < sourcePageCount;

  /// Se o resultado difere do documento de origem.
  bool get isChanged =>
      removesPages || pages.indexed.any((e) => e.$2 != PlannedPage(e.$1 + 1));

  /// Leva a página de [from] para que fique na posição [to].
  PagePlan move(int from, int to) {
    RangeError.checkValidIndex(from, pages, 'from');
    RangeError.checkValidIndex(to, pages, 'to');
    if (from == to) return this;
    final next = [...pages];
    next.insert(to, next.removeAt(from));
    return _then(next);
  }

  /// Gira as páginas no sentido horário. Um valor negativo gira ao contrário.
  PagePlan rotate(Set<int> positions, {int quarterTurns = 1}) {
    _check(positions);
    if (positions.isEmpty || quarterTurns % 4 == 0) return this;
    return _then([
      for (final (i, page) in pages.indexed)
        positions.contains(i)
            ? PlannedPage(
                page.number,
                quarterTurns: (page.quarterTurns + quarterTurns) % 4,
              )
            : page,
    ]);
  }

  /// Falhas: [CannotRemoveAllPages].
  Result<PagePlan> remove(Set<int> positions) {
    _check(positions);
    if (positions.isEmpty) return Ok(this);
    if (positions.length == pages.length) {
      return const Err(CannotRemoveAllPages());
    }
    return Ok(
      _then([
        for (final (i, page) in pages.indexed)
          if (!positions.contains(i)) page,
      ]),
    );
  }

  /// Um plano novo só com as páginas escolhidas, na ordem da tela, para gerar
  /// um arquivo à parte. Este plano não muda. Falhas: [NoPageSelected].
  Result<PagePlan> extract(Set<int> positions) {
    _check(positions);
    if (positions.isEmpty) return const Err(NoPageSelected());
    return Ok(
      PagePlan._(
        sourcePageCount,
        List.unmodifiable([
          for (final (i, page) in pages.indexed)
            if (positions.contains(i)) page,
        ]),
        null,
      ),
    );
  }

  /// O plano de antes da última mudança, ou este mesmo se não houver.
  PagePlan undo() => _previous ?? this;

  PagePlan _then(List<PlannedPage> next) =>
      PagePlan._(sourcePageCount, List.unmodifiable(next), this);

  void _check(Set<int> positions) {
    for (final position in positions) {
      RangeError.checkValidIndex(position, pages, 'positions');
    }
  }
}
