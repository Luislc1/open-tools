/// O que o processamento e a exportação dizem e ouvem do lado nativo.
library;

import '../../domain/scan_page.dart';
import '../scanner.g.dart';

/// A receita de [page] para a ponte.
PageRecipe pageRecipe(ScanPage page) => PageRecipe(
  path: page.path,
  corners: [
    for (final point in page.corners.points) ...[point.x, point.y],
  ],
  quarterTurns: page.quarterTurns,
  filter: switch (page.filter) {
    ScanFilter.original => PageFilter.original,
    ScanFilter.vivid => PageFilter.vivid,
    ScanFilter.lighten => PageFilter.lighten,
    ScanFilter.grayscale => PageFilter.grayscale,
    ScanFilter.blackAndWhite => PageFilter.blackAndWhite,
  },
);

/// A falha de um código da ponte. [pageNumber] é a página da sessão em que se
/// estava, quando há uma. A mensagem do erro nunca é lida: pode levar caminhos.
ScanFailure scanFailureOf(String code, {int? pageNumber}) {
  ScanFailure rejected(ScanImageProblem problem) =>
      ScanImageRejected(problem, pageNumber: pageNumber);
  return switch (code) {
    'unreadable' => rejected(ScanImageProblem.unreadable),
    'unsupported-format' => rejected(ScanImageProblem.unsupportedFormat),
    'too-large' => rejected(ScanImageProblem.tooLarge),
    'out-of-space' => const ScanOutOfSpace(),
    'out-of-memory' => const ScanOutOfMemory(),
    'cancelled' => const ScanCancelled(),
    _ => const ScanOperationFailed(),
  };
}
