import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';
import '../theme/tokens.dart';
import 'pressable.dart';
import 'secondary_button.dart';

/// O escurecimento atrás do painel, como no protótipo.
const _barrierOpacity = 0.6;

/// Painel que pergunta antes de apagar. Fechar sem escolher é manter.
///
/// Só responde depois que o painel sai da tela, e até lá nenhum toque passa: um
/// painel saindo deixaria o segundo de um toque duplo cair na tela de baixo.
Future<bool> confirmDeletion(
  BuildContext context, {
  required String question,
  required String detail,
  required String confirmLabel,
  required String keepLabel,
}) async {
  final overlay = Overlay.of(context, rootOverlay: true);
  Future<void>? gone;
  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    // Quem pinta é o painel, que acompanha a troca de tema com ele aberto.
    backgroundColor: Colors.transparent,
    elevation: 0,
    barrierColor: Colors.black.withValues(alpha: _barrierOpacity),
    barrierLabel: keepLabel,
    sheetAnimationStyle: reduceMotionOf(context)
        ? AnimationStyle.noAnimation
        : null,
    builder: (context) {
      gone ??= _blockTouchesWhileLeaving(ModalRoute.of(context)!, overlay);
      return _ConfirmSheet(
        question: question,
        detail: detail,
        confirmLabel: confirmLabel,
        keepLabel: keepLabel,
      );
    },
  );
  await gone;
  return confirmed ?? false;
}

/// Do fechamento, por botão, toque fora ou arraste, até o painel sumir.
Future<void> _blockTouchesWhileLeaving(
  ModalRoute<Object?> route,
  OverlayState overlay,
) async {
  final blocker = OverlayEntry(
    builder: (_) => const AbsorbPointer(child: SizedBox.expand()),
  );
  await route.popped;
  overlay.insert(blocker);
  await route.completed;
  blocker
    ..remove()
    ..dispose();
}

class _ConfirmSheet extends StatelessWidget {
  const _ConfirmSheet({
    required this.question,
    required this.detail,
    required this.confirmLabel,
    required this.keepLabel,
  });

  final String question;
  final String detail;
  final String confirmLabel;
  final String keepLabel;

  @override
  Widget build(BuildContext context) {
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
      child: _content(context, colors),
    );
  }

  Widget _content(BuildContext context, AppColors colors) {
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
              question,
              textScaler: MediaQuery.textScalerOf(context)
                  .clamp(maxScaleFactor: AppTextScale.large),
              style: AppText.headline.copyWith(color: colors.ink),
            ),
          ),
          const SizedBox(height: 8),
          Text(detail, style: AppText.body.copyWith(color: colors.ink)),
          const SizedBox(height: 22),
          _DangerButton(
            label: confirmLabel,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: 10),
          SecondaryButton(
            label: keepLabel,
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
