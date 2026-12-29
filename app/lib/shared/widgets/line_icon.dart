import 'package:material_ui/material_ui.dart';

import '../../core/module/tool_module.dart';
import '../theme/tokens.dart';

/// Os ícones de `docs/design/icones`, traço por traço.
abstract final class LineIcons {
  static const forward = ToolIcon([IconPath('M9.5 5l7 7-7 7')]);
  static const back = ToolIcon([IconPath('M14.5 5L7.5 12l7 7')]);
  static const plus = ToolIcon([IconPath('M12 5v14M5 12h14')]);
  static const check = ToolIcon([IconPath('M5 12.5l4.5 4.5L19 7.5')]);

  /// Só para a lista de segurança, que abre para baixo.
  static const down = ToolIcon([IconPath('M5 9.5l7 7 7-7')]);

  static const alert = ToolIcon([
    IconCircle(12, 12, 9),
    IconPath('M12 7.3v5.2M12 16.4h.01', knockout: true),
  ]);
  static const ok = ToolIcon([
    IconCircle(12, 12, 9),
    IconPath('M8 12.3l2.8 2.8 5.3-5.7', knockout: true),
  ]);
  static const info = ToolIcon([
    IconCircle(12, 12, 9),
    IconPath('M12 11.3v5M12 7.7h.01', knockout: true),
  ]);

  static const menu = ToolIcon([
    IconRect(4, 4, 6, 6, 1.6),
    IconRect(14, 4, 6, 6, 1.6),
    IconRect(4, 14, 6, 6, 1.6),
    IconRect(14, 14, 6, 6, 1.6),
  ]);
  static const history = ToolIcon([
    IconCircle(12, 12, 8.6),
    IconPath('M12 7.2V12l3.2 2', knockout: true),
  ]);
  static const profile = ToolIcon([
    IconCircle(12, 8, 3.9),
    IconPath('M4.6 20c.5-3.9 3.3-5.8 7.4-5.8s6.9 1.9 7.4 5.8z'),
  ]);

  static const wifi = ToolIcon([
    IconPath('M3 9.6a13 13 0 0 1 18 0M6.4 13.4a8.2 8.2 0 0 1 11.2 0'),
    IconCircle(12, 17.6, 1.3, filled: true),
  ]);
  static const link = ToolIcon([
    IconPath(
      'M10 14a4.2 4.2 0 0 0 6 0l3.2-3.2a4.2 4.2 0 0 0-6-6L12 6'
      'M14 10a4.2 4.2 0 0 0-6 0l-3.2 3.2a4.2 4.2 0 0 0 6 6L12 18',
    ),
  ]);
  static const text = ToolIcon([
    IconRect(4, 3.5, 16, 17, 3),
    IconPath('M8 8.5h8M8 12.5h8M8 16.5h4'),
  ]);
  static const contact = ToolIcon([
    IconRect(3, 5, 18, 14, 3),
    IconCircle(8.6, 10.3, 1.6),
    IconPath(
      'M6 15.4c.5-1.2 1.4-1.8 2.6-1.8s2.1.6 2.6 1.8M14.8 10h2.8M14.8 14h2.8',
    ),
  ]);

  static const qrCode = ToolIcon([
    IconRect(4, 4, 6, 6, 1.6),
    IconRect(14, 4, 6, 6, 1.6),
    IconRect(4, 14, 6, 6, 1.6),
    IconPath('M14 14h2.5v2.5M20 14h.01M14 20h.01M17.5 20H20v-2.5'),
  ]);
  static const pdf = ToolIcon([
    IconPath(
      'M13.5 3.5H7.5a2.5 2.5 0 0 0-2.5 2.5v12a2.5 2.5 0 0 0 2.5 2.5h9'
      'a2.5 2.5 0 0 0 2.5-2.5V9zM13.5 3.5V9H19M9 13h6M9 16.6h4',
    ),
  ]);
  static const scanner = ToolIcon([
    IconPath(
      'M4 8V6.5A2.5 2.5 0 0 1 6.5 4H8M16 4h1.5A2.5 2.5 0 0 1 20 6.5V8'
      'M20 16v1.5a2.5 2.5 0 0 1-2.5 2.5H16M8 20H6.5A2.5 2.5 0 0 1 4 17.5V16'
      'M3 12h18',
    ),
  ]);
  static const image = ToolIcon([
    IconRect(3, 4.5, 18, 15, 3),
    IconCircle(8.2, 9.4, 0.9, filled: true),
    IconPath('M3.6 17.2l4.8-4 3.2 2.7 4-4.6 5 5'),
  ]);
  static const converter = ToolIcon([
    IconPath('M4 8h15M15.5 4.5L19 8l-3.5 3.5M20 16H5M8.5 12.5L5 16l3.5 3.5'),
  ]);
  static const media = ToolIcon([
    IconRect(3, 4.5, 18, 15, 3),
    IconPath('M10.2 9.2v5.6l4.6-2.8z', filled: true),
  ]);
  static const texts = ToolIcon([IconPath('M5 7.5V5h14v2.5M12 5v14M9 19h6')]);
  static const calculator = ToolIcon([
    IconRect(5, 3, 14, 18, 3),
    IconPath('M9 7.5h6M9 12.2h.01M15 12.2h.01M9 16.5h.01M15 16.5h.01'),
  ]);
}

/// Decorativo: o rótulo fica em quem usa o ícone.
class LineIcon extends StatelessWidget {
  const LineIcon(
    this.icon, {
    super.key,
    this.color,
    this.size = AppSizes.icon,
    this.fill,
    this.drawn,
  });

  final ToolIcon icon;

  /// Sem valor, a cor do texto em volta.
  final Color? color;
  final double size;

  /// Com valor, as formas ficam cheias, e os detalhes de dentro são desenhados
  /// nesta cor, que é a de trás.
  final Color? fill;

  /// A parte do traço já desenhada, de 0 a 1. Sem valor, o ícone inteiro.
  final Animation<double>? drawn;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _LineIconPainter(
        icon,
        color ?? DefaultTextStyle.of(context).style.color!,
        fill,
        drawn,
      ),
    );
  }
}

class _LineIconPainter extends CustomPainter {
  const _LineIconPainter(this.icon, this.color, this.knockout, this.drawn)
    : super(repaint: drawn);

  final ToolIcon icon;
  final Color color;
  final Color? knockout;
  final Animation<double>? drawn;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / ToolIcon.size);
    for (final part in icon.parts) {
      final (path, solid) = switch (part) {
        IconPath() => (iconPathFrom(part.data), part.filled),
        IconCircle(:final x, :final y, :final radius) => (
          Path()
            ..addOval(Rect.fromCircle(center: Offset(x, y), radius: radius)),
          part.filled || knockout != null,
        ),
        IconRect(:final x, :final y, :final width, :final height) => (
          Path()..addRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(x, y, width, height),
              Radius.circular(part.radius),
            ),
          ),
          knockout != null,
        ),
      };
      final inside = part is IconPath && part.knockout ? knockout : null;
      // O "z" de uma forma fechada também a enche no ícone cheio.
      final closed =
          knockout != null && part is IconPath && part.data.endsWith('z');
      final paint = Paint()
        ..color = inside ?? color
        ..strokeWidth = AppSizes.iconStroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      if (solid || closed) {
        canvas.drawPath(path, paint..style = PaintingStyle.fill);
      }
      final shown = drawn?.value ?? 1;
      canvas.drawPath(
        shown < 1 ? _start(path, shown) : path,
        paint..style = PaintingStyle.stroke,
      );
    }
  }

  @override
  bool shouldRepaint(_LineIconPainter old) =>
      old.icon != icon ||
      old.color != color ||
      old.knockout != knockout ||
      old.drawn != drawn;

  static Path _start(Path path, double fraction) {
    final result = Path();
    for (final metric in path.computeMetrics()) {
      result.addPath(
        metric.extractPath(0, metric.length * fraction),
        Offset.zero,
      );
    }
    return result;
  }
}

/// Lê o `d` de um `path` de SVG, só com os comandos que [IconPath] aceita.
@visibleForTesting
Path iconPathFrom(String data) {
  final tokens = RegExp(r'[a-zA-Z]|-?(\d*\.\d+|\d+)')
      .allMatches(data)
      .map((match) => match[0]!)
      .toList();
  final path = Path();
  var at = 0;
  var current = Offset.zero;
  var start = Offset.zero;
  // O segundo controle da última curva, que o "s" espelha.
  Offset? control;
  var command = '';
  double number() => double.parse(tokens[at++]);
  while (at < tokens.length) {
    if (RegExp('[a-zA-Z]').hasMatch(tokens[at])) command = tokens[at++];
    final relative = command == command.toLowerCase();
    final base = relative ? current : Offset.zero;
    Offset point() => base + Offset(number(), number());
    Offset? curve;
    switch (command.toLowerCase()) {
      case 'm':
        current = point();
        start = current;
        path.moveTo(current.dx, current.dy);
        // Pares seguintes são linhas.
        command = relative ? 'l' : 'L';
      case 'l':
        current = point();
        path.lineTo(current.dx, current.dy);
      case 'h':
        current = Offset(number() + base.dx, current.dy);
        path.lineTo(current.dx, current.dy);
      case 'v':
        current = Offset(current.dx, number() + base.dy);
        path.lineTo(current.dx, current.dy);
      case 'c' || 's':
        final first = command.toLowerCase() == 'c'
            ? point()
            : current * 2 - (control ?? current);
        curve = point();
        current = point();
        path.cubicTo(
          first.dx,
          first.dy,
          curve.dx,
          curve.dy,
          current.dx,
          current.dy,
        );
      case 'a':
        final radius = Radius.elliptical(number(), number());
        final rotation = number();
        final large = number() == 1;
        final clockwise = number() == 1;
        current = point();
        path.arcToPoint(
          current,
          radius: radius,
          rotation: rotation,
          largeArc: large,
          clockwise: clockwise,
        );
      case 'z':
        path.close();
        current = start;
      default:
        throw FormatException('Comando não aceito no ícone', data);
    }
    control = curve;
  }
  return path;
}
