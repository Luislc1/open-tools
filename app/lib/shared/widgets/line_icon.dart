import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Ícone de traço da barra e das ações: cantos retos, nas medidas dos SVGs do
/// desenho.
enum LineIcons {
  /// Seta da ação principal.
  arrow(Size(22, 16), [
    _Line([Offset(0, 8), Offset(20, 8)]),
    _Line([Offset(13, 1), Offset(20, 8), Offset(13, 15)]),
  ]),

  /// Voltar, no cabeçalho de ferramenta.
  back(Size(12, 20), [
    _Line([Offset(11, 1), Offset(2, 10), Offset(11, 19)]),
  ], stroke: 2.6),

  /// Linha que abre outra tela.
  forward(Size(10, 16), [
    _Line([Offset(1, 1), Offset(8, 8), Offset(1, 15)]),
  ]),

  /// Abre uma lista de opções.
  down(Size(10, 7), [
    _Line([Offset(1, 1), Offset(5, 5), Offset(9, 1)]),
  ], stroke: 2),

  /// Acrescentar, como na amostra do logo.
  plus(Size(18, 18), [
    _Line([Offset(9, 0), Offset(9, 18)]),
    _Line([Offset(0, 9), Offset(18, 9)]),
  ]),

  check(Size(16, 12), [
    _Line([Offset(1, 6), Offset(6, 11), Offset(15, 1)]),
  ]),

  menu(Size(24, 24), [
    _Line.rect(2.2, 2.2, 7.6, 7.6),
    _Line.rect(14.2, 2.2, 7.6, 7.6),
    _Line.rect(2.2, 14.2, 7.6, 7.6),
    _Line.rect(14.2, 14.2, 7.6, 7.6),
  ]),

  history(Size(24, 24), [
    _Line.rect(2, 2, 20, 20),
    _Line([Offset(12, 7), Offset(12, 13), Offset(17, 13)]),
  ]),

  profile(Size(24, 24), [
    _Line.rect(7.2, 2.2, 9.6, 9.6),
    _Line.rect(2.2, 16.2, 19.6, 5.6),
  ]);

  const LineIcons(this.size, this._lines, {this.stroke = AppSizes.iconStroke});

  final Size size;
  final List<_Line> _lines;
  final double stroke;
}

final class _Line {
  const _Line(this.points) : rect = null;

  const _Line.rect(double x, double y, double width, double height)
    : points = const [],
      rect = (x, y, width, height);

  final List<Offset> points;
  final (double, double, double, double)? rect;

  void addTo(Path path) {
    if (rect case (final x, final y, final width, final height)) {
      path.addRect(Rect.fromLTWH(x, y, width, height));
    } else {
      path.addPolygon(points, false);
    }
  }
}

/// Decorativo: o rótulo fica em quem usa o ícone.
class LineIcon extends StatelessWidget {
  const LineIcon(this.icon, {super.key, this.color, this.filled = false});

  final LineIcons icon;

  /// Sem valor, a cor do texto em volta.
  final Color? color;

  /// Preenche as formas fechadas, como no item atual da barra.
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: icon.size,
      painter: _LineIconPainter(
        icon,
        color ?? DefaultTextStyle.of(context).style.color!,
        filled,
      ),
    );
  }
}

class _LineIconPainter extends CustomPainter {
  const _LineIconPainter(this.icon, this.color, this.filled);

  final LineIcons icon;
  final Color color;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    for (final line in icon._lines) {
      line.addTo(path);
    }
    final paint = Paint()
      ..color = color
      ..strokeWidth = icon.stroke;
    if (filled) canvas.drawPath(path, paint..style = PaintingStyle.fill);
    canvas.drawPath(path, paint..style = PaintingStyle.stroke);
  }

  @override
  bool shouldRepaint(_LineIconPainter old) =>
      old.icon != icon || old.color != color || old.filled != filled;
}
