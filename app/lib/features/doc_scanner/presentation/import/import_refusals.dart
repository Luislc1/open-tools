import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/notice.dart';
import 'import_messages.dart';
import 'import_result.dart';

/// A caixa das fotos que não entraram, para a tela de revisão e para a de
/// "Nenhuma foto entrou".
class ImportRefusals extends StatelessWidget {
  const ImportRefusals({
    super.key,
    required this.refusals,
    required this.othersStayed,
    this.onDismiss,
  });

  final List<ImportRefusal> refusals;

  /// Há outras páginas ou fotos que continuam.
  final bool othersStayed;

  /// Sem valor, não há "Entendi".
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.fromLTRB(
          AppSizes.screenMargin,
          8,
          AppSizes.screenMargin,
          6,
        ),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.control),
          border: Border.all(color: colors.error, width: AppSizes.errorBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            Notice.errorTitle(
              othersStayed
                  ? l10n.scannerImportRefusedKept(refusals.length)
                  : l10n.scannerImportRefusedNone(refusals.length),
              live: false,
            ),
            for (final refusal in refusals)
              Text(
                importRefusalMessage(l10n, refusal),
                style: AppText.support.copyWith(color: colors.ink),
              ),
            if (onDismiss case final dismiss?)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: dismiss,
                  child: Text(l10n.scannerImportDismiss),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
