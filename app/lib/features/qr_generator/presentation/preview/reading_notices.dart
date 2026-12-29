import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/notice.dart';
import '../../domain/qr_style.dart';
import 'contrast_message.dart';
import 'reading_check.dart';

/// A frase sobre o resultado da conferência, ou `null` se não houver o que
/// dizer.
///
/// O detector é bem mais tolerante que uma câmera: "lida" nunca esconde o aviso
/// de contraste, e a confirmação só aparece com as cores boas.
String? readingMessage(
  AppLocalizations l10n,
  QrStyle style,
  QrReading reading,
) => switch (reading) {
  QrReading.readable when style.contrast is GoodContrast => l10n.qrReadingOk,
  QrReading.unreadable => l10n.qrReadingFailed,
  QrReading.unavailable => l10n.qrReadingUnavailable,
  QrReading.readable || QrReading.none => null,
};

/// Os avisos sobre a leitura do código na tela de criação. A tela anuncia o
/// resultado quando ele muda; por isso o aviso dele não se anuncia sozinho.
List<Widget> readingNotices(
  AppLocalizations l10n,
  QrStyle style,
  QrReading reading,
) {
  final contrast = style.contrast;
  final message = readingMessage(l10n, style, reading);
  return [
    if (contrast is! GoodContrast)
      Notice.error(contrastMessage(l10n, contrast), centered: true),
    if (message != null)
      switch (reading) {
        QrReading.unreadable => Notice.error(
          message,
          live: false,
          centered: true,
        ),
        QrReading.unavailable => Notice.neutral(message, centered: true),
        _ => Notice.good(message, centered: true),
      }
    // Guarda o lugar da linha, para a prévia não mudar de tamanho quando o
    // resultado chega.
    else if (reading == QrReading.none && contrast is GoodContrast)
      Notice.space(),
  ];
}
