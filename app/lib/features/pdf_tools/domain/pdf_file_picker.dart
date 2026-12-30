import '../../../core/result.dart';
import 'pdf_failure.dart';
import 'pdf_task.dart';
import 'picked_file.dart';

export 'pdf_failure.dart';
export 'pdf_task.dart';
export 'picked_file.dart';

enum ImageOrigin { gallery, files }

/// Escolhe arquivos e cuida das cópias de trabalho.
///
/// A lista vem na ordem da escolha, e vazia se a pessoa desistiu. É tudo ou
/// nada: com `Err`, nenhuma cópia fica no aparelho.
///
/// `onProgress` só recebe [PdfProcessing], em bytes, e só depois que o seletor
/// do iOS devolve os arquivos. Depois de `cancel`, o resultado é
/// `Err(PdfCancelled())`. Se o seletor ainda não respondeu, a resposta sai na
/// hora e o que ele entregar depois é apagado.
///
/// Falhas: [PdfPermissionDenied], [PdfOutOfSpace], [PdfCancelled] e
/// [PdfOperationFailed].
abstract interface class PdfFilePicker {
  Future<Result<List<PickedFile>>> pickPdfs({
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  });

  /// Da galeria, o nome original não é conhecido e vem um nome genérico. A
  /// escolha não pede permissão, e a cópia vem no formato da foto, que pode não
  /// ser um dos aceitos no PDF: quem a usa confere.
  Future<Result<List<PickedFile>>> pickImages(
    ImageOrigin origin, {
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  });

  /// Apaga as cópias. Não falha: o que sobrar sai na próxima abertura.
  Future<void> discard(List<PickedFile> files);
}
