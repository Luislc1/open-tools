import '../../../core/result.dart';
import 'image_page.dart';
import 'pdf_failure.dart';
import 'pdf_output.dart';
import 'pdf_task.dart';

export 'image_page.dart';
export 'pdf_failure.dart';
export 'pdf_output.dart';
export 'pdf_task.dart';

/// Cria um PDF com uma imagem por página.
abstract interface class ImagePdfBuilder {
  /// Lê o tamanho e a orientação. Falhas: [PdfUnsupportedImage],
  /// [PdfOutOfMemory] e [PdfOperationFailed].
  Future<Result<PdfImage>> inspect(PickedFile file);

  /// Uma página por item de [pages], na ordem. Lista vazia é erro de
  /// programação.
  ///
  /// Localização, data e demais dados das fotos não vão no arquivo. JPEG entra
  /// sem recompressão, e HEIC vira JPEG de alta qualidade. As regras de
  /// andamento e cancelamento estão em `pdf_task.dart`.
  ///
  /// Falhas: [PdfUnsupportedImage], [PdfOutOfSpace], [PdfOutOfMemory],
  /// [PdfCancelled] e [PdfOperationFailed].
  Future<Result<PdfOutput>> build(
    List<ImagePageLayout> pages, {
    required String name,
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  });
}
