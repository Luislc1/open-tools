import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../../shared/theme/motion.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/pressable.dart';

/// Arrastar para a esquerda mostra a ação de apagar. O leitor de tela não
/// arrasta: quem usa este widget põe a mesma ação no nó do item.
class SwipeToDelete extends StatefulWidget {
  const SwipeToDelete({
    super.key,
    required this.label,
    required this.onDelete,
    required this.child,
  });

  final String label;
  final VoidCallback onDelete;
  final Widget child;

  @override
  State<SwipeToDelete> createState() => _SwipeToDeleteState();
}

class _SwipeToDeleteState extends State<SwipeToDelete>
    with SingleTickerProviderStateMixin {
  static const _width = 100.0;
  static const _gap = 12.0;
  static const _duration = Duration(milliseconds: 160);
  static const _flingVelocity = 300.0;

  late final _open = AnimationController(
    vsync: this,
    duration: _duration,
    animationBehavior: AnimationBehavior.preserve,
  );

  double get _actionWidth =>
      _width * min(AppTextScale.of(context), AppTextScale.large);

  void _settle(double velocity) {
    final open = velocity.abs() > _flingVelocity
        ? velocity < 0
        : _open.value > 0.5;
    final target = open ? 1.0 : 0.0;
    if (reduceMotionOf(context)) {
      _open.value = target;
    } else {
      _open.animateTo(target);
    }
  }

  @override
  void dispose() {
    _open.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final width = _actionWidth;
    return GestureDetector(
      excludeFromSemantics: true,
      onHorizontalDragUpdate: (details) =>
          _open.value -= details.primaryDelta! / (width + _gap),
      onHorizontalDragEnd: (details) => _settle(details.primaryVelocity!),
      onHorizontalDragCancel: () => _settle(0),
      child: ClipRect(
        child: AnimatedBuilder(
          animation: _open,
          child: widget.child,
          builder: (context, child) => Stack(
            children: [
              if (_open.value > 0)
                Positioned(
                  top: 6,
                  bottom: 6,
                  right: 0,
                  width: width,
                  child: Pressable(
                    color: colors.error,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.control),
                    ),
                    onTap: widget.onDelete,
                    child: Semantics(
                      button: true,
                      child: Center(
                        child: Text(
                          widget.label,
                          textAlign: TextAlign.center,
                          style: AppText.bodyStrong.copyWith(
                            color: colors.background,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              Transform.translate(
                offset: Offset(-_open.value * (width + _gap), 0),
                child: child,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
