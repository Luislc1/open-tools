import 'dart:typed_data';

import '../../../core/result.dart';
import 'pdf_failure.dart';
import 'pdf_source.dart';

export 'pdf_failure.dart';
export 'pdf_source.dart';

/// Lê um PDF sem alterá-lo.
abstract interface class PdfReader {
  /// Um arquivo por vez, para a recusa de um não afetar os outros. PDF assinado
  /// é aceito. Com mais de [PdfSource.maxPageCount] páginas, devolve
  /// [PdfTooManyPages]. Falhas: [PdfPasswordProtected], [PdfCorrupted],
  /// [PdfRestricted], [PdfTooManyPages], [PdfOutOfMemory] e
  /// [PdfOperationFailed].
  Future<Result<PdfSource>> read(PickedFile file);

  /// Miniatura em PNG de uma página, na rotação que ela tem no arquivo, com o
  /// maior lado de [maxSide] pixels. [pageNumber] vai de 1 a
  /// `source.pageCount`; fora disso é erro de programação. Falhas:
  /// [PdfCorrupted], [PdfOutOfMemory] e [PdfOperationFailed].
  Future<Result<Uint8List>> thumbnail(
    PdfSource source, {
    required int pageNumber,
    required int maxSide,
  });
}
