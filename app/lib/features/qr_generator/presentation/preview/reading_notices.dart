import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/notice.dart';
import '../../domain/qr_style.dart';
import 'contrast_message.dart';
import 'reading_check.dart';

/// Os avisos sobre a leitura do código na tela de criação.
///
/// O detector é bem mais tolerante que uma câmera: "lida" nunca esconde o aviso
/// de contraste, e a confirmação só aparece com as cores boas.
List<Widget> readingNotices(
  AppLocalizations l10n,
  QrStyle style,
  QrReading reading,
) {
  final contrast = style.contrast;
  final goodColors = contrast is GoodContrast;
  return [
    if (!goodColors) Notice.error(contrastMessage(l10n, contrast)),
    switch (reading) {
      QrReading.readable when goodColors => Notice.good(
        l10n.qrReadingOk,
        live: true,
      ),
      QrReading.unreadable => Notice.error(l10n.qrReadingFailed),
      QrReading.unavailable => Notice.neutral(
        l10n.qrReadingUnavailable,
        live: true,
      ),
      QrReading.readable || QrReading.none => const SizedBox.shrink(),
    },
  ];
}
