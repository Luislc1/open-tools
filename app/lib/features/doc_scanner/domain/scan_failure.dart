/// Falhas esperadas do digitalizador. Nenhuma leva caminho, nome de arquivo ou
/// conteúdo, para poder ir para log sem expor o documento.
library;

import '../../../core/failure.dart';

/// Falha da câmera, do processamento ou da exportação.
sealed class ScanFailure extends Failure {
  const ScanFailure();
}

/// O aparelho não tem a câmera de documentos, como no simulador.
final class ScanCameraUnavailable extends ScanFailure {
  const ScanCameraUnavailable();
}

/// A pessoa, ou uma restrição do aparelho, não deixou o app usar a câmera.
final class ScanPermissionDenied extends ScanFailure {
  const ScanPermissionDenied();
}

/// A pessoa cancelou o processamento. Desistir da câmera não é falha: ela
/// devolve uma lista vazia.
final class ScanCancelled extends ScanFailure {
  const ScanCancelled();
}

/// Por que uma foto não pode ser usada. A tela escolhe a mensagem.
enum ScanImageProblem {
  /// Está corrompida, sumiu ou não é uma imagem.
  unreadable,

  /// É uma imagem de um formato que o app não usa.
  unsupportedFormat,

  /// Passa de `ScanImageSize.maxPixels`.
  tooLarge,
}

/// A foto não abre ou não pode ser usada.
final class ScanImageRejected extends ScanFailure {
  const ScanImageRejected(this.problem, {this.pageNumber});

  final ScanImageProblem problem;

  /// Posição da página na sessão, a partir de 1, quando a falha é de uma
  /// página que já está nela.
  final int? pageNumber;
}

final class ScanOutOfSpace extends ScanFailure {
  const ScanOutOfSpace();
}

final class ScanOutOfMemory extends ScanFailure {
  const ScanOutOfMemory();
}

/// Qualquer outro problema. O iOS nem sempre diz o motivo.
final class ScanOperationFailed extends ScanFailure {
  const ScanOperationFailed();
}

/// Uma mudança na sessão que as regras não deixam fazer. A sessão e o recorte
/// atuais continuam como estavam.
sealed class ScanEditFailure extends Failure {
  const ScanEditFailure();
}

/// Por que os quatro cantos foram recusados. A tela escolhe a mensagem.
enum CornerProblem {
  /// Algum canto está fora da imagem.
  outsideImage,

  /// Os lados se cruzam, um canto aponta para dentro, três cantos estão em
  /// linha ou a ordem está invertida.
  notConvex,

  /// Lado ou área abaixo do mínimo de `ScanCorners`.
  tooSmall,
}

final class InvalidCorners extends ScanEditFailure {
  const InvalidCorners(this.problem);

  final CornerProblem problem;
}

/// A sessão passaria de `ScanSession.maxPages`.
final class ScanPageLimitReached extends ScanEditFailure {
  const ScanPageLimitReached({required this.maxPages});

  final int maxPages;
}
