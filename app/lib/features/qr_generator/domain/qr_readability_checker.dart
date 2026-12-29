import '../../../core/failure.dart';
import '../../../core/result.dart';
import 'exported_file.dart';

export 'exported_file.dart';

sealed class QrReadabilityFailure extends Failure {
  const QrReadabilityFailure();
}

/// Não deu para conferir. A exportação continua permitida.
final class ReadabilityUnavailable extends QrReadabilityFailure {
  const ReadabilityUnavailable();
}

abstract interface class QrReadabilityChecker {
  /// `true` se o detector lê em [image], um PNG, exatamente [expectedText].
  /// Falhas: [QrReadabilityFailure].
  Future<Result<bool>> check({
    required ExportedFile image,
    required String expectedText,
  });
}
