import '../../../core/failure.dart';
import '../../../core/result.dart';
import 'exported_file.dart';

export 'exported_file.dart';

sealed class FileShareFailure extends Failure {
  const FileShareFailure();
}

final class SharingUnavailable extends FileShareFailure {
  const SharingUnavailable();
}

/// Cancelar não é falha.
enum ShareOutcome { completed, cancelled }

abstract interface class FileSharer {
  /// Falhas: [FileShareFailure].
  Future<Result<ShareOutcome>> share(ExportedFile file);
}
