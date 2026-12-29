import '../failure.dart';
import '../result.dart';

sealed class FileShareFailure extends Failure {
  const FileShareFailure();
}

final class SharingUnavailable extends FileShareFailure {
  const SharingUnavailable();
}

/// Não coube a cópia com o nome sugerido.
final class SharingOutOfSpace extends FileShareFailure {
  const SharingOutOfSpace();
}

/// Cancelar não é falha.
enum ShareOutcome { completed, cancelled }

/// Um arquivo a entregar pela folha de compartilhamento.
final class SharedFile {
  const SharedFile({required this.path, required this.mimeType, this.name});

  final String path;
  final String mimeType;

  /// Nome sugerido, com a extensão e sem barras, que o destino recebe no lugar
  /// do nome de [path]. Sem ele, vale o de [path]. Não vai para log.
  final String? name;
}

abstract interface class FileSharer {
  /// Abre uma só folha com todos os [files], na ordem. Lista vazia ou nome com
  /// barra é erro de programação. Os arquivos continuam onde estão: quem chama
  /// decide, por `ExportedFiles`, quando apagá-los. Falhas: [FileShareFailure].
  Future<Result<ShareOutcome>> share(List<SharedFile> files);
}
