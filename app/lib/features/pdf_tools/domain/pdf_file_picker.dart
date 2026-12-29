import '../../../core/result.dart';
import 'pdf_failure.dart';
import 'picked_file.dart';

export 'pdf_failure.dart';
export 'picked_file.dart';

enum ImageOrigin { gallery, files }

/// Escolhe arquivos e cuida das cópias de trabalho.
///
/// A lista vem na ordem da escolha, e vazia se a pessoa desistiu. Falhas:
/// [PdfOutOfSpace] e [PdfOperationFailed].
abstract interface class PdfFilePicker {
  Future<Result<List<PickedFile>>> pickPdfs();

  Future<Result<List<PickedFile>>> pickImages(ImageOrigin origin);

  /// Apaga as cópias. Não falha: o que sobrar sai na próxima abertura.
  Future<void> discard(List<PickedFile> files);
}
