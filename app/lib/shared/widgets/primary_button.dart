import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'line_icon.dart';

/// A ação principal da tela: ativa, desligada (sem [onPressed]) ou em andamento.
/// Ocupa a largura disponível; a margem é de quem usa.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
  });

  /// Em andamento, diz o que está sendo feito, como "Preparando o PNG".
  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final enabled = onPressed != null && !busy;
    final foreground = enabled ? colors.background : colors.secondary;
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: enabled,
        liveRegion: busy,
        child: Material(
          color: enabled ? colors.ink : colors.background,
          shape: enabled
              ? const RoundedRectangleBorder()
              : RoundedRectangleBorder(
                  side: BorderSide(
                    color: colors.control,
                    width: AppSizes.controlBorder,
                  ),
                ),
          child: InkWell(
            onTap: enabled ? onPressed : null,
            highlightColor: colors.background.withValues(alpha: 0.2),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSizes.buttonHeight,
                minWidth: double.infinity,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.screenMargin,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: AppText.button.copyWith(color: foreground),
                      ),
                    ),
                    if (busy || enabled) const SizedBox(width: 16),
                    if (busy)
                      const ExcludeSemantics(child: _ProgressBlocks())
                    else if (enabled)
                      LineIcon(LineIcons.arrow, color: foreground),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Progresso em blocos. Fica parado com "Reduzir Movimento".
class _ProgressBlocks extends StatefulWidget {
  const _ProgressBlocks();

  @override
  State<_ProgressBlocks> createState() => _ProgressBlocksState();
}

class _ProgressBlocksState extends State<_ProgressBlocks>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: AppMotion.progressCycle,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final current = (_controller.value * AppMotion.progressSteps).floor();
        return Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            for (var i = 0; i < AppMotion.progressSteps; i++)
              ColoredBox(
                color: i == current ? colors.ink : colors.control,
                child: const SizedBox.square(dimension: 8),
              ),
          ],
        );
      },
    );
  }
}
