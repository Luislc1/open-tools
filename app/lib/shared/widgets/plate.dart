import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// A placa esmaltada: a cor da ferramenta, o filete branco e um parafuso de
/// cada lado. Dentro dela entram só branco e botões brancos.
class Plate extends StatelessWidget {
  const Plate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return CustomPaint(
      painter: PlatePainter(color: colors.plate, thread: colors.onPlate),
      child: Padding(
        padding: AppPlate.padding,
        child: DefaultTextStyle.merge(
          style: TextStyle(color: colors.onPlate),
          child: child,
        ),
      ),
    );
  }
}

/// A placa inteira ou, com [header], presa no alto da tela: só os cantos de
/// baixo são redondos e o filete sobe até a borda.
class PlatePainter extends CustomPainter {
  const PlatePainter({
    required this.color,
    required this.thread,
    this.header = false,
    this.holeCenter,
  });

  final Color color;
  final Color thread;
  final bool header;

  /// Altura dos furos. Sem valor, o meio.
  final double? holeCenter;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    const corner = Radius.circular(AppRadii.plate);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        bounds,
        topLeft: header ? Radius.zero : corner,
        topRight: header ? Radius.zero : corner,
        bottomLeft: corner,
        bottomRight: corner,
      ),
      Paint()..color = color,
    );

    const inset = AppPlate.threadInset + AppPlate.threadStroke / 2;
    final line = Paint()
      ..color = thread
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppPlate.threadStroke;
    canvas.save();
    canvas.clipRect(bounds);
    canvas.drawRRect(
      RRect.fromLTRBR(
        inset,
        // No cabeçalho o alto do filete fica fora da tela.
        header ? -size.height : inset,
        size.width - inset,
        size.height - inset,
        const Radius.circular(AppRadii.thread),
      ),
      line,
    );
    canvas.restore();

    const radius = AppPlate.holeDiameter / 2;
    final y = holeCenter ?? size.height / 2;
    for (final x in [inset, size.width - inset]) {
      final center = Offset(x, y);
      canvas.drawCircle(
        center,
        radius + AppPlate.holeGap,
        Paint()..color = color,
      );
      canvas.drawCircle(
        center,
        radius - AppPlate.holeStroke / 2,
        line..strokeWidth = AppPlate.holeStroke,
      );
    }
  }

  @override
  bool shouldRepaint(PlatePainter old) =>
      old.color != color ||
      old.thread != thread ||
      old.header != header ||
      old.holeCenter != holeCenter;
}
