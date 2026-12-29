import '../../../core/result.dart';
import 'image_page.dart';
import 'pdf_failure.dart';
import 'pdf_output.dart';
import 'pdf_task.dart';

export 'image_page.dart';
export 'pdf_failure.dart';
export 'pdf_file_name.dart';
export 'pdf_output.dart';
export 'pdf_task.dart';

/// Cria um PDF com uma imagem por página.
abstract interface class ImagePdfBuilder {
  /// Lê o tamanho e a orientação pelo cabeçalho, sem decodificar a imagem.
  ///
  /// Recusa com [PdfUnsupportedImage] e o motivo:
  /// [UnsupportedImageReason.unsupportedFormat] se não for JPEG, PNG nem HEIC,
  /// [UnsupportedImageReason.unreadable] se não abrir e
  /// [UnsupportedImageReason.tooLarge] acima de [PdfImage.maxPixels], para um
  /// arquivo pequeno não estourar a memória. Falhas: [PdfUnsupportedImage],
  /// [PdfOutOfMemory] e [PdfOperationFailed].
  Future<Result<PdfImage>> inspect(PickedFile file);

  /// Uma página por item de [pages], na ordem. Lista vazia é erro de
  /// programação.
  ///
  /// Localização, data e demais dados das fotos não vão no arquivo. JPEG entra
  /// sem recompressão, mas sem os blocos APP1 (EXIF e XMP), APP13 (IPTC) e os
  /// comentários: ficam só a imagem e o perfil de cor. HEIC vira JPEG de alta
  /// qualidade. Como a marca de orientação sai, a orientação é aplicada no
  /// desenho.
  ///
  /// [name] é uma sugestão sem extensão. O motor a passa por `pdfFileName`, que
  /// limpa o texto e acrescenta `.pdf`, e o resultado é o `PdfOutput.name`. As
  /// regras de andamento e cancelamento estão em `pdf_task.dart`.
  ///
  /// Se uma imagem já inspecionada não abrir mais na hora de desenhar, devolve
  /// [PdfUnsupportedImage] com [UnsupportedImageReason.unreadable].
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
