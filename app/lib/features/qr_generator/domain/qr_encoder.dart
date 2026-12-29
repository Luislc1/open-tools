import '../../../core/failure.dart';
import '../../../core/result.dart';
import 'qr_content.dart';
import 'qr_matrix.dart';

sealed class QrEncodingFailure extends Failure {
  const QrEncodingFailure();
}

/// O conteúdo não cabe em um QR Code.
final class QrCapacityExceeded extends QrEncodingFailure {
  const QrCapacityExceeded();
}

abstract interface class QrEncoder {
  /// Matriz de `content.payload` em UTF-8, sempre com correção de erro alta.
  /// Falhas: [QrEncodingFailure].
  Result<QrMatrix> encode(QrContent content);
}
