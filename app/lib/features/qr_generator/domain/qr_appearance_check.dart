import '../../../core/result.dart';
import 'qr_matrix.dart';
import 'qr_readability_checker.dart';
import 'qr_style.dart';

export 'qr_readability_checker.dart' show ReadabilityUnavailable;

/// Confere a leitura do código com a aparência que ele tem agora.
abstract interface class QrAppearanceCheck {
  /// `true` se o código desenhado com [style] é lido como [expectedText]. Não
  /// deixa arquivo para trás. Falhas: [ReadabilityUnavailable].
  ///
  /// [expectedText] pode conter senha: nunca vai para log, erro ou nome de
  /// arquivo.
  Future<Result<bool>> check({
    required QrMatrix matrix,
    required QrStyle style,
    required String expectedText,
  });
}
