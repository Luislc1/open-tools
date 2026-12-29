import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/theme/motion.dart';
import '../../shared/theme/tokens.dart';
import '../../shared/widgets/pressable.dart';
import '../../shared/widgets/secondary_button.dart';

/// O escurecimento atrás do painel, como no protótipo.
const _barrierOpacity = 0.6;

/// Pergunta antes de apagar o contato. Fechar sem escolher é manter.
///
/// Só responde depois que o painel sai da tela: até lá, quem chamou não deve
/// aceitar toques, que ainda atravessam um painel saindo.
Future<bool> confirmProfileDeletion(BuildContext context) async {
  Future<Object?>? gone;
  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    // Quem pinta é o painel, que acompanha a troca de tema com ele aberto.
    backgroundColor: Colors.transparent,
    elevation: 0,
    barrierColor: Colors.black.withValues(alpha: _barrierOpacity),
    barrierLabel: AppLocalizations.of(context).profileKeep,
    sheetAnimationStyle: reduceMotionOf(context)
        ? AnimationStyle.noAnimation
        : null,
    builder: (context) {
      gone = ModalRoute.of(context)?.completed;
      return const _DeleteProfileSheet();
    },
  );
  await gone;
  return confirmed ?? false;
}

class _DeleteProfileSheet extends StatelessWidget {
  const _DeleteProfileSheet();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Material(
      color: colors.background,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadii.plate),
        ),
        // No preto, o painel precisa de borda para se separar do fundo.
        side: Theme.of(context).brightness == Brightness.dark
            ? BorderSide(color: colors.control, width: AppSizes.controlBorder)
            : BorderSide.none,
      ),
      child: _content(context, l10n, colors),
    );
  }

  Widget _content(
    BuildContext context,
    AppLocalizations l10n,
    AppColors colors,
  ) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSizes.screenMargin,
        26,
        AppSizes.screenMargin,
        MediaQuery.paddingOf(context).bottom + 8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            namesRoute: true,
            child: Text(
              l10n.profileDeleteQuestion,
              textScaler: MediaQuery.textScalerOf(context)
                  .clamp(maxScaleFactor: AppTextScale.large),
              style: AppText.headline.copyWith(color: colors.ink),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.profileDeleteDetail,
            style: AppText.body.copyWith(color: colors.ink),
          ),
          const SizedBox(height: 22),
          _DangerButton(
            label: l10n.profileDeleteConfirm,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: 10),
          SecondaryButton(
            label: l10n.profileKeep,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    );
  }
}

/// A ação que apaga, na cor de erro.
class _DangerButton extends StatelessWidget {
  const _DangerButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Pressable(
          color: colors.error,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.control),
          ),
          onTap: onPressed,
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSizes.buttonHeight),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            alignment: Alignment.center,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: AppText.button.copyWith(color: colors.background),
            ),
          ),
        ),
      ),
    );
  }
}
