import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'line_icon.dart';

/// Frase sob o conteúdo: confirmação, erro (com ícone, além da cor) ou
/// orientação.
class Notice extends StatelessWidget {
  const Notice.good(this.message, {super.key}) : _kind = _Kind.good;
  const Notice.error(this.message, {super.key}) : _kind = _Kind.error;
  const Notice.neutral(this.message, {super.key}) : _kind = _Kind.neutral;

  final String message;
  final _Kind _kind;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = switch (_kind) {
      _Kind.good => colors.ink,
      _Kind.error => colors.error,
      _Kind.neutral => colors.secondary,
    };
    final icon = switch (_kind) {
      _Kind.good => LineIcon(LineIcons.check, color: color),
      _Kind.error => CustomPaint(
        size: const Size.square(18),
        painter: _ErrorIconPainter(color, colors.background),
      ),
      _Kind.neutral => null,
    };
    return Semantics(
      container: true,
      liveRegion: _kind == _Kind.error,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSizes.screenMargin,
          14,
          AppSizes.screenMargin,
          0,
        ),
        child: Row(
          crossAxisAlignment: _kind == _Kind.error
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [
            if (icon != null) ...[icon, const SizedBox(width: 10)],
            Expanded(
              child: Text(
                message,
                style: AppText.support.copyWith(color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _Kind { good, error, neutral }

/// Quadrado cheio com a exclamação recortada na cor do fundo.
class _ErrorIconPainter extends CustomPainter {
  const _ErrorIconPainter(this.color, this.background);

  final Color color;
  final Color background;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = color);
    final mark = Paint()..color = background;
    canvas.drawRect(const Rect.fromLTWH(8, 3, 2, 8), mark);
    canvas.drawRect(const Rect.fromLTWH(8, 13, 2, 2), mark);
  }

  @override
  bool shouldRepaint(_ErrorIconPainter old) =>
      old.color != color || old.background != background;
}
