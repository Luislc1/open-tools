import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';
import '../theme/tokens.dart';
import 'line_icon.dart';
import 'pressable.dart';

/// A ação principal da tela: ativa, desligada (sem [onPressed]), em andamento
/// ou concluída. Ocupa a largura disponível; a margem é de quem usa.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.done = false,
  });

  /// Em andamento, diz o que está sendo feito, como "Preparando o PNG".
  /// Concluída, o que aconteceu, como "Pronto".
  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  /// Mostra o visto se desenhando, com um toque tátil leve, e não responde ao
  /// toque. Quem usa o mantém por [AppMotion.doneHold].
  final bool done;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final enabled = onPressed != null && !busy && !done;
    final filled = enabled || done;
    final foreground = filled ? colors.background : colors.secondary;
    final text = Text(
      label,
      textAlign: TextAlign.center,
      style: AppText.button.copyWith(color: foreground),
    );
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: enabled,
        liveRegion: busy || done,
        child: Material(
          color: filled ? colors.ink : colors.disabled,
          borderRadius: BorderRadius.circular(AppRadii.control),
          clipBehavior: Clip.antiAlias,
          child: Pressable(
            onTap: enabled ? onPressed : null,
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(
                minHeight: AppSizes.buttonHeight,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              // `heightFactor` para não esticar quando a altura é livre.
              child: Center(
                heightFactor: 1,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 12,
                  children: [
                    if (done) _DoneCheck(color: foreground),
                    Flexible(child: text),
                    if (busy) const ExcludeSemantics(child: _ProgressBlocks()),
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
    // Quem decide se anima é [reduceMotionOf]; o controller não encurta.
    animationBehavior: AnimationBehavior.preserve,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotionOf(context)) {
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
              DecoratedBox(
                decoration: BoxDecoration(
                  color: i == current ? colors.ink : colors.control,
                  borderRadius: BorderRadius.circular(2),
                ),
                child: const SizedBox.square(dimension: 8),
              ),
          ],
        );
      },
    );
  }
}

/// O visto de "Pronto", que se desenha ao aparecer. Com "Reduzir Movimento", já
/// vem desenhado.
class _DoneCheck extends StatefulWidget {
  const _DoneCheck({required this.color});

  final Color color;

  @override
  State<_DoneCheck> createState() => _DoneCheckState();
}

class _DoneCheckState extends State<_DoneCheck>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: AppMotion.doneStroke,
    animationBehavior: AnimationBehavior.preserve,
  );
  late final _stroke = CurvedAnimation(
    parent: _controller,
    curve: AppMotion.doneStrokeCurve,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotionOf(context)) {
      _controller.value = 1;
    } else if (!_started) {
      _controller.forward();
    }
    if (!_started) HapticFeedback.lightImpact();
    _started = true;
  }

  @override
  void dispose() {
    _stroke.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LineIcon(LineIcons.check, color: widget.color, drawn: _stroke);
  }
}
