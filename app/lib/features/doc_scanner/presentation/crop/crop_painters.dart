import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../../../shared/theme/tokens.dart';
import '../../domain/page_processor.dart';

/// Quanto o lado de fora da folha escurece.
const _veilOpacity = 0.5;

/// A sombra da lupa.
const _shadowOpacity = 0.3;
const _shadowBlur = 18.0;
const _shadowDrop = 6.0;

const _borderWidth = 2.0;
const _borderUnderWidth = 4.5;
const _dash = 6.0;
const _gap = 5.0;

/// As cores que aparecem sobre qualquer foto, iguais nos dois temas.
typedef CropInk = ({Color light, Color dark});

CropInk cropInkOf(BuildContext context) =>
    (light: context.colors.onPlate, dark: context.colors.onShortcut);

/// O ponto do recorte na tela, com a foto em [photo].
Offset cornerOffset(Rect photo, ScanPoint point) =>
    photo.topLeft + Offset(point.x * photo.width, point.y * photo.height);

void _paintPhoto(
  Canvas canvas, {
  required ui.Image image,
  required Rect photo,
  required List<ScanPoint> points,
  required bool invalid,
  required CropInk ink,
  double zoom = 1,
}) {
  canvas.drawImageRect(
    image,
    Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
    photo,
    Paint()..filterQuality = FilterQuality.medium,
  );
  final quad = Path()
    ..addPolygon([for (final p in points) cornerOffset(photo, p)], true);
  canvas.drawPath(
    Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(photo)
      ..addPath(quad, Offset.zero),
    Paint()..color = ink.dark.withValues(alpha: _veilOpacity),
  );
  final line = Paint()
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round;
  // Com a lupa, a linha continua com a mesma espessura na tela.
  canvas.drawPath(
    quad,
    line
      ..color = ink.dark
      ..strokeWidth = _borderUnderWidth / zoom,
  );
  canvas.drawPath(
    invalid ? _dashed(quad, _dash / zoom, _gap / zoom) : quad,
    line
      ..color = ink.light
      ..strokeWidth = _borderWidth / zoom,
  );
}

Path _dashed(Path path, double dash, double gap) {
  final result = Path();
  for (final metric in path.computeMetrics()) {
    for (var at = 0.0; at < metric.length; at += dash + gap) {
      result.addPath(metric.extractPath(at, at + dash), Offset.zero);
    }
  }
  return result;
}

/// A foto inteira, o véu fora da folha e a borda, tracejada quando os cantos
/// não valem.
class CropPhotoPainter extends CustomPainter {
  const CropPhotoPainter({
    required this.image,
    required this.photo,
    required this.points,
    required this.invalid,
    required this.ink,
  });

  final ui.Image image;
  final Rect photo;
  final List<ScanPoint> points;
  final bool invalid;
  final CropInk ink;

  @override
  void paint(Canvas canvas, Size size) => _paintPhoto(
    canvas,
    image: image,
    photo: photo,
    points: points,
    invalid: invalid,
    ink: ink,
  );

  @override
  bool shouldRepaint(CropPhotoPainter old) =>
      old.image != image ||
      old.photo != photo ||
      old.points != points ||
      old.invalid != invalid ||
      old.ink != ink;
}

/// A lupa: o que está em volta do canto arrastado, ampliado, com uma mira.
class CropMagnifier extends StatelessWidget {
  const CropMagnifier({
    super.key,
    required this.image,
    required this.photo,
    required this.points,
    required this.corner,
    required this.invalid,
  });

  static const size = 112.0;
  static const zoom = 3.0;

  final ui.Image image;
  final Rect photo;
  final List<ScanPoint> points;
  final ScanCorner corner;
  final bool invalid;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size.square(size),
    painter: _MagnifierPainter(
      image: image,
      photo: photo,
      points: points,
      focus: cornerOffset(photo, points[corner.index]),
      invalid: invalid,
      ink: cropInkOf(context),
    ),
  );
}

class _MagnifierPainter extends CustomPainter {
  const _MagnifierPainter({
    required this.image,
    required this.photo,
    required this.points,
    required this.focus,
    required this.invalid,
    required this.ink,
  });

  static const _cross = 11.0;

  final ui.Image image;
  final Rect photo;
  final List<ScanPoint> points;
  final Offset focus;
  final bool invalid;
  final CropInk ink;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2;
    // Antes da foto, que cobre o que a sombra tem por dentro.
    canvas.drawCircle(
      center.translate(0, _shadowDrop),
      radius + 4.5,
      BoxShadow(
        color: Colors.black.withValues(alpha: _shadowOpacity),
        blurRadius: _shadowBlur,
      ).toPaint(),
    );
    final circle = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));
    canvas.save();
    canvas.clipPath(circle);
    canvas.drawColor(ink.light, BlendMode.src);
    canvas.translate(center.dx, center.dy);
    canvas.scale(CropMagnifier.zoom);
    canvas.translate(-focus.dx, -focus.dy);
    _paintPhoto(
      canvas,
      image: image,
      photo: photo,
      points: points,
      invalid: invalid,
      ink: ink,
      zoom: CropMagnifier.zoom,
    );
    canvas.restore();

    final ring = Paint()..style = PaintingStyle.stroke;
    canvas.drawCircle(
      center,
      radius + 3.5,
      ring
        ..color = ink.dark
        ..strokeWidth = 2,
    );
    canvas.drawCircle(
      center,
      radius + 1.25,
      ring
        ..color = ink.light
        ..strokeWidth = 2.5,
    );
    for (final (color, width) in [(ink.dark, 4.0), (ink.light, 2.0)]) {
      final paint = Paint()
        ..color = color
        ..strokeWidth = width;
      canvas.drawLine(
        center.translate(-_cross, 0),
        center.translate(_cross, 0),
        paint,
      );
      canvas.drawLine(
        center.translate(0, -_cross),
        center.translate(0, _cross),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_MagnifierPainter old) =>
      old.image != image ||
      old.photo != photo ||
      old.points != points ||
      old.focus != focus ||
      old.invalid != invalid ||
      old.ink != ink;
}
