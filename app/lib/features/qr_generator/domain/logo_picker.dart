import '../../../core/failure.dart';
import '../../../core/result.dart';
import 'qr_style.dart';

sealed class LogoPickFailure extends Failure {
  const LogoPickFailure();
}

final class LogoPermissionDenied extends LogoPickFailure {
  const LogoPermissionDenied();
}

/// A imagem não abre ou está em um formato que o app não lê.
final class LogoUnsupportedImage extends LogoPickFailure {
  const LogoUnsupportedImage();
}

/// Desistir de escolher não é falha.
sealed class LogoPick {
  const LogoPick();
}

final class LogoPicked extends LogoPick {
  const LogoPicked(this.image);

  final LogoImage image;
}

final class LogoPickCancelled extends LogoPick {
  const LogoPickCancelled();
}

abstract interface class LogoPicker {
  /// Falhas: [LogoPickFailure].
  Future<Result<LogoPick>> pick();
}
