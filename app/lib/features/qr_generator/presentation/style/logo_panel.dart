import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/secondary_button.dart';
import 'qr_style_view_model.dart';

/// A aba Logo: o logo atual com as ações, ou o motivo de não ter dado certo.
class LogoPanel extends StatelessWidget {
  const LogoPanel({
    super.key,
    required this.hasLogo,
    required this.state,
    required this.onPick,
    required this.onRemove,
  });

  final bool hasLogo;
  final LogoState state;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final failed = state is LogoDenied || state is LogoRejected;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Com uma falha, a escolha fica no botão do bloco abaixo.
        if (!failed || hasLogo) _line(context, l10n, failed),
        if (state is LogoDenied)
          _block(
            context,
            title: Semantics(
              liveRegion: true,
              child: Text(l10n.qrLogoDeniedTitle, style: AppText.bodyStrong),
            ),
            message: l10n.qrLogoDeniedMessage,
            action: l10n.qrLogoRetry,
          ),
        if (state is LogoRejected)
          _block(
            context,
            title: Notice.errorTitle(l10n.qrLogoInvalidTitle),
            message: l10n.qrLogoInvalidMessage,
            action: l10n.qrLogoChoose,
          ),
      ],
    );
  }

  Widget _line(BuildContext context, AppLocalizations l10n, bool failed) {
    final large = AppTextScale.of(context) >= AppTextScale.singleColumn;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSizes.screenMargin),
      constraints: const BoxConstraints(minHeight: 66),
      padding: EdgeInsets.symmetric(vertical: large ? 8 : 0),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: context.colors.line,
            width: AppSizes.divider,
          ),
        ),
      ),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 20,
          children: [
            Text(
              hasLogo ? l10n.qrLogoChosen : l10n.qrLogoNone,
              style: AppText.bodyStrong,
            ),
            Wrap(
              spacing: 20,
              children: [
                if (!failed)
                  TextButton(
                    onPressed: onPick,
                    child: Text(
                      hasLogo ? l10n.qrLogoReplace : l10n.qrLogoChoose,
                    ),
                  ),
                if (hasLogo)
                  TextButton(
                    onPressed: onRemove,
                    child: Text(
                      l10n.qrLogoRemove,
                      semanticsLabel: l10n.qrLogoRemoveLabel,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _block(
    BuildContext context, {
    required Widget title,
    required String message,
    required String action,
  }) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSizes.screenMargin,
      18,
      AppSizes.screenMargin,
      0,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        title,
        const SizedBox(height: 6),
        Text(
          message,
          style: AppText.support.copyWith(color: context.colors.secondary),
        ),
        const SizedBox(height: 24),
        SecondaryButton(label: action, onPressed: onPick),
      ],
    ),
  );
}
