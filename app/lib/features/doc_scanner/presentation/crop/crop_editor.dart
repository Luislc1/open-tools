import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/motion.dart';
import '../../../../shared/theme/tokens.dart';
import '../../domain/page_processor.dart';
import 'crop_messages.dart';
import 'crop_painters.dart';
import 'crop_view_model.dart';

/// A foto com as quatro alças e a lupa. Os cantos são do domínio: frações da
/// foto, a partir do alto à esquerda.
class CropEditor extends StatefulWidget {
  const CropEditor({
    super.key,
    required this.image,
    required this.points,
    required this.invalid,
    required this.onMove,
    required this.onDragStart,
    required this.onDragEnd,
    required this.onStep,
  });

  final ui.Image image;
  final List<ScanPoint> points;
  final bool invalid;
  final void Function(ScanCorner corner, ScanPoint to) onMove;
  final VoidCallback onDragStart;
  final VoidCallback onDragEnd;

  /// Uma ação do VoiceOver. Com [announcePosition], o valor do elemento não é
  /// relido pelo sistema e a posição precisa ser anunciada.
  final void Function(
    ScanCorner corner,
    double dx,
    double dy, {
    required bool announcePosition,
  })
  onStep;

  /// O toque de cada alça.
  static const handleTouch = 48.0;

  /// Em volta da foto.
  static const margin = 18.0;

  static Key handleKey(ScanCorner corner) => ValueKey(corner);
  static const magnifierKey = ValueKey('crop-magnifier');

  @override
  State<CropEditor> createState() => _CropEditorState();
}

class _Drag {
  const _Drag(this.pointer, this.corner, this.from, this.start);

  final int pointer;
  final ScanCorner corner;
  final Offset from;
  final ScanPoint start;
}

class _CropEditorState extends State<CropEditor> {
  _Drag? _drag;

  /// Fica onde estava enquanto some.
  bool _lensAtBottom = false;

  void _down(ScanCorner corner, PointerDownEvent event) {
    // Um canto por vez.
    if (_drag != null) return;
    setState(() {
      _drag = _Drag(
        event.pointer,
        corner,
        event.position,
        widget.points[corner.index],
      );
    });
    widget.onDragStart();
  }

  /// Pelo deslocamento do dedo, para o canto não saltar ao ser tocado.
  void _move(PointerMoveEvent event, Size photo) {
    final drag = _drag;
    if (drag == null || drag.pointer != event.pointer) return;
    final delta = event.position - drag.from;
    widget.onMove(
      drag.corner,
      ScanPoint(
        drag.start.x + delta.dx / photo.width,
        drag.start.y + delta.dy / photo.height,
      ),
    );
  }

  void _up(PointerEvent event) {
    if (_drag?.pointer != event.pointer) return;
    setState(() => _drag = null);
    widget.onDragEnd();
  }

  Rect _photoIn(Size area) {
    final room = Size(
      max(1, area.width - CropEditor.margin * 2),
      max(1, area.height - CropEditor.margin * 2),
    );
    final image = widget.image;
    final scale = min(room.width / image.width, room.height / image.height);
    return Rect.fromCenter(
      center: area.center(Offset.zero),
      width: image.width * scale,
      height: image.height * scale,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final area = constraints.biggest;
        final photo = _photoIn(area);
        final drag = _drag;
        if (drag != null) {
          _lensAtBottom = widget.points[drag.corner.index].y < 0.5;
        }
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: Semantics(
                image: true,
                label: l10n.scannerCropPhoto,
                child: CustomPaint(
                  painter: CropPhotoPainter(
                    image: widget.image,
                    photo: photo,
                    points: widget.points,
                    invalid: widget.invalid,
                    ink: cropInkOf(context),
                  ),
                ),
              ),
            ),
            for (final corner in ScanCorner.values)
              _positioned(l10n, corner, photo, area),
            // No meio da borda oposta ao canto, longe do dedo.
            Positioned(
              left: photo.center.dx - CropMagnifier.size / 2,
              top: _lensAtBottom
                  ? photo.bottom - CropMagnifier.size + 14
                  : photo.top - 14,
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: AnimatedSwitcher(
                    duration: reduceMotionOf(context)
                        ? Duration.zero
                        : AppMotion.flipReduced,
                    child: drag == null
                        ? const SizedBox.square(dimension: CropMagnifier.size)
                        : CropMagnifier(
                            key: CropEditor.magnifierKey,
                            image: widget.image,
                            photo: photo,
                            points: widget.points,
                            corner: drag.corner,
                            invalid: widget.invalid,
                          ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Na beirada, o toque desliza para dentro da área, para continuar inteiro,
  /// e o círculo fica no canto.
  Widget _positioned(
    AppLocalizations l10n,
    ScanCorner corner,
    Rect photo,
    Size area,
  ) {
    const touch = CropEditor.handleTouch;
    final center = cornerOffset(photo, widget.points[corner.index]);
    final left = max(0.0, min(center.dx - touch / 2, area.width - touch));
    final top = max(0.0, min(center.dy - touch / 2, area.height - touch));
    return Positioned(
      left: left,
      top: top,
      width: touch,
      height: touch,
      child: _handle(
        l10n,
        corner,
        photo.size,
        center - Offset(left + touch / 2, top + touch / 2),
      ),
    );
  }

  Widget _handle(
    AppLocalizations l10n,
    ScanCorner corner,
    Size photo,
    Offset knob,
  ) {
    final point = widget.points[corner.index];
    String after(double dx, double dy) => cornerPosition(
      l10n,
      ScanPoint((point.x + dx).clamp(0.0, 1.0), (point.y + dy).clamp(0.0, 1.0)),
    );
    const step = CropViewModel.step;
    VoidCallback move(double dx, double dy) =>
        () => widget.onStep(corner, dx, dy, announcePosition: true);
    return Semantics(
      key: CropEditor.handleKey(corner),
      container: true,
      slider: true,
      sortKey: OrdinalSortKey(corner.index.toDouble()),
      label: cornerName(l10n, corner),
      value: cornerPosition(l10n, point),
      // Deslizar para cima sobe o canto.
      increasedValue: after(0, -step),
      decreasedValue: after(0, step),
      onIncrease: () =>
          widget.onStep(corner, 0, -step, announcePosition: false),
      onDecrease: () => widget.onStep(corner, 0, step, announcePosition: false),
      customSemanticsActions: {
        CustomSemanticsAction(label: l10n.scannerCropMoveLeft): move(-step, 0),
        CustomSemanticsAction(label: l10n.scannerCropMoveRight): move(step, 0),
        CustomSemanticsAction(label: l10n.scannerCropMoveUp): move(0, -step),
        CustomSemanticsAction(label: l10n.scannerCropMoveDown): move(0, step),
      },
      // Ganha a disputa do gesto na hora: arrastar um canto não rola a tela
      // nem volta à tela anterior.
      child: RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        gestures: {
          EagerGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
                EagerGestureRecognizer.new,
                (_) {},
              ),
        },
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (event) => _down(corner, event),
          onPointerMove: (event) => _move(event, photo),
          onPointerUp: _up,
          onPointerCancel: _up,
          child: CustomPaint(
            size: const Size.square(CropEditor.handleTouch),
            painter: _Knob(
              dragging: _drag?.corner == corner,
              ink: cropInkOf(context),
              offset: knob,
            ),
          ),
        ),
      ),
    );
  }
}

/// Um círculo branco com dois anéis; arrastando, vira um anel vazio, para o
/// ponto exato ficar à vista.
class _Knob extends CustomPainter {
  const _Knob({
    required this.dragging,
    required this.ink,
    required this.offset,
  });

  /// Do meio do toque até o canto.
  final Offset offset;

  final bool dragging;
  final CropInk ink;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(offset);
    void ring(double inner, double width, Color color) => canvas.drawCircle(
      center,
      inner + width / 2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = color,
    );
    if (dragging) {
      ring(7, 2.5, ink.light);
      ring(9.5, 2, ink.dark);
    } else {
      canvas.drawCircle(center, 13, Paint()..color = ink.light);
      ring(13, 2.5, ink.dark);
      ring(15.5, 2, ink.light);
    }
  }

  @override
  bool shouldRepaint(_Knob old) =>
      old.dragging != dragging || old.ink != ink || old.offset != offset;
}
