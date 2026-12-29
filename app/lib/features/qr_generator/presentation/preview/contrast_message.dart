import 'dart:math';

import '../../../../l10n/app_localizations.dart';
import '../../domain/qr_style.dart';

/// A frase sobre o contraste das cores.
///
/// O número é cortado na primeira casa, nunca arredondado para cima: 4,49 vira
/// "4,4", e não "4,5" ao lado de um aviso de baixo contraste.
String contrastMessage(AppLocalizations l10n, ContrastAssessment contrast) {
  // A folga cobre o erro de ponto flutuante de razões exatas, como 21.
  double cut(double ratio) => (ratio * 10 + 1e-9).floor() / 10;
  return switch (contrast) {
    GoodContrast(:final ratio) => l10n.qrContrastGood(cut(ratio)),
    LowContrast(:final ratio) => l10n.qrContrastLow(
      min(cut(ratio), minContrastRatio - 0.1),
    ),
    CodeNotDarker() => l10n.qrContrastNotDarker,
  };
}
