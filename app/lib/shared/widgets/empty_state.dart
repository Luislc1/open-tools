import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'dashed_border.dart';
import 'scaled_text.dart';

/// Tela sem conteúdo: o contorno de uma placa que ainda não existe, título,
/// explicação e uma ação. Vai dentro de uma área com rolagem.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.title, this.message, this.action});

  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.screenMargin,
        44,
        AppSizes.screenMargin,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CustomPaint(
            size: const Size(AppPlate.emptyWidth, AppPlate.emptyHeight),
            painter: DashedBorderPainter(colors.control),
            foregroundPainter: _HolesPainter(colors.control),
          ),
          const SizedBox(height: 22),
          ScaledText(
            title,
            style: AppText.headline,
            maxScale: AppTextScale.large,
          ),
          if (message != null) ...[
            const SizedBox(height: 4),
            Text(
              message!,
              style: AppText.support.copyWith(color: colors.secondary),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    );
  }
}

class _HolesPainter extends CustomPainter {
  const _HolesPainter(this.color);

  final Color color;

  /// Do lado da placa até o meio do furo.
  static const _inset = 13.5;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppPlate.holeStroke;
    for (final x in [_inset, size.width - _inset]) {
      canvas.drawCircle(
        Offset(x, size.height / 2),
        (AppPlate.holeDiameter - AppPlate.holeStroke) / 2,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_HolesPainter old) => old.color != color;
}
