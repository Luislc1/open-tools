import '../../../core/result.dart';
import 'scan_failure.dart';

export 'scan_failure.dart';

/// A câmera de documentos do aparelho.
abstract interface class DocumentCamera {
  /// Abre a câmera e devolve um arquivo de trabalho por página fotografada, na
  /// ordem das fotos, sem os dados delas, como localização e data. Desistir
  /// devolve a lista vazia.
  ///
  /// A permissão só é pedida aqui. É tudo ou nada: com `Err`, nenhum arquivo
  /// fica no aparelho. A câmera não limita a quantidade de páginas: se não
  /// couberem na `ScanSession`, quem chamou descarta os arquivos com
  /// `PageProcessor.discard`.
  ///
  /// Falhas: [ScanCameraUnavailable], [ScanPermissionDenied], [ScanOutOfSpace],
  /// [ScanOutOfMemory] e [ScanOperationFailed].
  Future<Result<List<String>>> scan();
}
