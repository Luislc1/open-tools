import 'dart:math';

import 'qr_color.dart';

/// Abaixo disto o código pode não ser lido.
const minContrastRatio = 4.5;

/// Avaliação das cores. É um aviso: não impede usar a combinação.
sealed class ContrastAssessment {
  const ContrastAssessment(this.ratio);

  /// Contraste WCAG entre as duas cores, de 1 a 21, sem arredondamento.
  ///
  /// Para exibir, corte as casas em vez de arredondar: 4,48 arredondado vira
  /// "4,5" ao lado de um aviso de baixo contraste.
  final double ratio;
}

final class GoodContrast extends ContrastAssessment {
  const GoodContrast(super.ratio);
}

final class LowContrast extends ContrastAssessment {
  const LowContrast(super.ratio);
}

/// Código igual ou mais claro que o fundo. Vale mais que o baixo contraste.
final class CodeNotDarker extends ContrastAssessment {
  const CodeNotDarker(super.ratio);
}

ContrastAssessment assessContrast({
  required QrColor code,
  required QrColor background,
}) {
  final codeLight = _luminance(code);
  final backgroundLight = _luminance(background);
  final ratio =
      (max(codeLight, backgroundLight) + 0.05) /
      (min(codeLight, backgroundLight) + 0.05);
  if (codeLight >= backgroundLight) return CodeNotDarker(ratio);
  if (ratio < minContrastRatio) return LowContrast(ratio);
  return GoodContrast(ratio);
}

/// Luminância relativa da WCAG 2.1.
double _luminance(QrColor color) {
  double linear(int channel) {
    final c = channel / 255;
    return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * linear(color.red) +
      0.7152 * linear(color.green) +
      0.0722 * linear(color.blue);
}
