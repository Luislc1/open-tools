import 'package:material_ui/material_ui.dart';

/// Desenho em módulos quadrados, sem suavização: `#` pinta, o resto é vazio.
///
/// Decorativo: fica fora da árvore de acessibilidade. Use tamanhos múltiplos da
/// largura da grade para os módulos caírem em valores inteiros.
class PixelGrid extends StatelessWidget {
  const PixelGrid(this.rows, {super.key, required this.size, this.color});

  final List<String> rows;
  final double size;

  /// Sem valor, a cor do texto em volta.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _PixelGridPainter(
        rows,
        color ?? DefaultTextStyle.of(context).style.color!,
      ),
    );
  }
}

class _PixelGridPainter extends CustomPainter {
  const _PixelGridPainter(this.rows, this.color);

  final List<String> rows;
  final Color color;

  static final _run = RegExp('#+');

  @override
  void paint(Canvas canvas, Size size) {
    final module = size.width / rows.length;
    // Um só caminho, para não sobrar fresta entre módulos vizinhos.
    final path = Path();
    for (var y = 0; y < rows.length; y++) {
      for (final run in _run.allMatches(rows[y])) {
        path.addRect(
          Rect.fromLTRB(
            run.start * module,
            y * module,
            run.end * module,
            (y + 1) * module,
          ),
        );
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..isAntiAlias = false,
    );
  }

  @override
  bool shouldRepaint(_PixelGridPainter old) =>
      old.rows != rows || old.color != color;
}
