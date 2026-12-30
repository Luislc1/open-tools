import '../../../core/failure.dart';

/// Falha ao escolher, ler ou gerar um arquivo.
sealed class PdfFailure extends Failure {
  const PdfFailure();
}

/// O PDF pede senha. O app não a contorna.
final class PdfPasswordProtected extends PdfFailure {
  const PdfPasswordProtected();
}

/// O arquivo não abre como PDF, ou não tem nenhuma página.
final class PdfCorrupted extends PdfFailure {
  const PdfCorrupted();
}

/// O PDF abre, mas tem alguma restrição de uso. O app não a contorna.
final class PdfRestricted extends PdfFailure {
  const PdfRestricted();
}

/// O PDF tem mais páginas que `PdfSource.maxPageCount`.
final class PdfTooManyPages extends PdfFailure {
  const PdfTooManyPages({required this.maxPages});

  final int maxPages;
}

/// Por que uma imagem foi recusada. A tela escolhe a mensagem.
enum UnsupportedImageReason {
  /// Passa de `PdfImage.maxPixels`.
  tooLarge,

  /// Não é JPEG, PNG nem HEIC.
  unsupportedFormat,

  /// Está em um formato aceito, mas não abre.
  unreadable,
}

final class PdfUnsupportedImage extends PdfFailure {
  const PdfUnsupportedImage(this.name, this.reason);

  /// Nome do arquivo recusado, só para a tela. Não vai para log.
  final String name;

  final UnsupportedImageReason reason;
}

/// A pessoa, ou uma restrição do aparelho, não deixou o app abrir a galeria.
final class PdfPermissionDenied extends PdfFailure {
  const PdfPermissionDenied();
}

final class PdfOutOfSpace extends PdfFailure {
  const PdfOutOfSpace();
}

final class PdfOutOfMemory extends PdfFailure {
  const PdfOutOfMemory();
}

/// A pessoa cancelou o processamento. Desistir de escolher um arquivo não é
/// falha: a escolha volta vazia.
final class PdfCancelled extends PdfFailure {
  const PdfCancelled();
}

/// Qualquer outro problema. O iOS nem sempre diz o motivo.
final class PdfOperationFailed extends PdfFailure {
  const PdfOperationFailed();
}
