import 'dart:typed_data';

import '../../../core/failure.dart';
import '../../../core/result.dart';
import 'contrast.dart';
import 'qr_color.dart';

export 'contrast.dart';
export 'qr_color.dart';

enum LogoFormat { png, jpeg }

/// Imagem escolhida para o logo. Os bytes são copiados e não mudam.
final class LogoImage {
  LogoImage({required Uint8List bytes, required this.format})
    : bytes = Uint8List.fromList(bytes).asUnmodifiableView();

  final Uint8List bytes;
  final LogoFormat format;
}

/// A largura pedida para o logo não está entre 0 e [QrLogo.maxWidthFraction].
final class InvalidLogoWidth extends Failure {
  const InvalidLogoWidth(this.widthFraction);

  final double widthFraction;
}

/// Logo no centro do código.
final class QrLogo {
  const QrLogo._(this.image, this.widthFraction);

  static const maxWidthFraction = 0.25;

  final LogoImage image;

  /// Parte da largura do código ocupada pelo logo, sem contar a margem.
  final double widthFraction;

  static Result<QrLogo> create(
    LogoImage image, {
    double widthFraction = maxWidthFraction,
  }) {
    // Escrito assim para recusar também `NaN`.
    if (!(widthFraction > 0 && widthFraction <= maxWidthFraction)) {
      return Err(InvalidLogoWidth(widthFraction));
    }
    return Ok(QrLogo._(image, widthFraction));
  }
}

/// Aparência do código.
final class QrStyle {
  const QrStyle({
    this.codeColor = QrColor.black,
    this.backgroundColor = QrColor.white,
    this.logo,
  });

  final QrColor codeColor;
  final QrColor backgroundColor;
  final QrLogo? logo;

  ContrastAssessment get contrast =>
      assessContrast(code: codeColor, background: backgroundColor);

  QrStyle withColors({QrColor? code, QrColor? background}) => QrStyle(
    codeColor: code ?? codeColor,
    backgroundColor: background ?? backgroundColor,
    logo: logo,
  );

  /// `null` remove o logo.
  QrStyle withLogo(QrLogo? logo) => QrStyle(
    codeColor: codeColor,
    backgroundColor: backgroundColor,
    logo: logo,
  );
}
