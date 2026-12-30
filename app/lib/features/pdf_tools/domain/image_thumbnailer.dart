import 'dart:typed_data';

import '../../../core/result.dart';
import 'image_page.dart';
import 'pdf_failure.dart';
import 'pdf_task.dart';

export 'image_page.dart';
export 'pdf_failure.dart';
export 'pdf_task.dart';

/// Reduz uma imagem sem abri-la no tamanho original.
abstract interface class ImageThumbnailer {
  /// Imagem pequena, sem metadados, já na orientação em que é vista, com o
  /// maior lado de até [maxSide] pixels. Menor que um é erro de programação.
  ///
  /// [image] tem de estar na pasta temporária do PDF. Falhas:
  /// [PdfUnsupportedImage], [PdfOutOfMemory], [PdfCancelled], depois de
  /// [PdfCancellation.cancel], e [PdfOperationFailed].
  Future<Result<Uint8List>> thumbnail(
    PdfImage image, {
    required int maxSide,
    PdfCancellation? cancellation,
  });
}
