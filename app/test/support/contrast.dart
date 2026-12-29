import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Contraste WCAG de cada texto à vista, com os limites do
/// `textContrastGuideline` do Flutter.
///
/// Aquele mede as duas cores nos pixels, em 1x: com letra fina e o antialias do
/// Linux, quase nenhum pixel tem a cor cheia da letra, e o resultado muda com a
/// máquina. Aqui a cor da letra é a aplicada no texto, com a opacidade de quem
/// está em volta, e a do fundo é a mais comum dos pixels da área dele.
const appliedContrast = _AppliedContrastGuideline();

class _AppliedContrastGuideline extends AccessibilityGuideline {
  const _AppliedContrastGuideline();

  static const _scale = 3.0;

  @override
  String get description => 'Todo texto tem o contraste do WCAG';

  @override
  Future<Evaluation> evaluate(WidgetTester tester) async {
    final view = tester.binding.renderViews.single;
    final ratio = _scale / view.flutterView.devicePixelRatio;
    final (width, pixels) = (await tester.binding.runAsync(() async {
      final image = await (view.debugLayer! as OffsetLayer).toImage(
        view.paintBounds,
        pixelRatio: ratio,
      );
      final data = (await image.toByteData())!;
      final width = image.width;
      image.dispose();
      return (width, data);
    }))!;

    final failures = <String>[];
    var checked = 0;
    final texts = find
        .byWidgetPredicate((w) => w is RichText || w is EditableText)
        .hitTestable();
    for (final element in texts.evaluate()) {
      if (_isDisabled(element)) continue;
      final (text, style) = switch (element.widget) {
        final RichText w => (w.text.toPlainText(), _firstStyle(w.text)),
        final EditableText w => (w.controller.text, w.style),
        _ => throw StateError('texto inesperado'),
      };
      final color = style?.color;
      // Sem letra ou transparente de propósito, como sob as reticências.
      if (text.trim().isEmpty || color == null || color.a == 0) continue;

      final box = element.renderObject! as RenderBox;
      final area = MatrixUtils.transformRect(
        box.getTransformTo(null),
        Offset.zero & box.size,
      );
      final background = _commonColor(pixels, width, area, _scale);
      final applied = Color.alphaBlend(
        color.withValues(alpha: color.a * _opacity(box)),
        background,
      );
      final found = _contrast(applied, background);
      final size = style!.fontSize ?? 12;
      final large =
          size >= 18 || (style.fontWeight == FontWeight.bold && size >= 14);
      final target = large ? 3.0 : 4.5;
      checked++;
      if (found < target - 0.01) {
        failures.add('"$text": ${found.toStringAsFixed(2)}, pede $target');
      }
    }
    if (checked == 0) return const Evaluation.fail('Nenhum texto conferido.');
    return failures.isEmpty
        ? const Evaluation.pass()
        : Evaluation.fail(failures.join('\n'));
  }

  static TextStyle? _firstStyle(InlineSpan span) {
    TextStyle? style = span.style;
    span.visitChildren((child) {
      if (child is TextSpan && child.text != null) {
        style = style?.merge(child.style) ?? child.style;
        return false;
      }
      return true;
    });
    return style;
  }

  /// O WCAG não cobra contraste de controle desligado.
  static bool _isDisabled(Element element) {
    var disabled = false;
    element.visitAncestorElements((ancestor) {
      final widget = ancestor.widget;
      disabled = widget is Semantics && widget.properties.enabled == false;
      return !disabled;
    });
    return disabled;
  }

  static double _opacity(RenderObject object) {
    var opacity = 1.0;
    for (RenderObject? node = object; node != null; node = node.parent) {
      if (node is RenderOpacity) opacity *= node.opacity;
      if (node is RenderAnimatedOpacity) opacity *= node.opacity.value;
    }
    return opacity;
  }

  static Color _commonColor(
    ByteData pixels,
    int width,
    Rect area,
    double scale,
  ) {
    final height = pixels.lengthInBytes ~/ 4 ~/ width;
    final count = <int, int>{};
    for (
      var y = max(0, (area.top * scale).floor());
      y < min(height, (area.bottom * scale).ceil());
      y++
    ) {
      for (
        var x = max(0, (area.left * scale).floor());
        x < min(width, (area.right * scale).ceil());
        x++
      ) {
        final rgba = pixels.getUint32((y * width + x) * 4);
        count[rgba] = (count[rgba] ?? 0) + 1;
      }
    }
    final rgba = count.entries.reduce((a, b) => b.value > a.value ? b : a).key;
    return Color((0xFF000000 | (rgba >> 8)) & 0xFFFFFFFF);
  }

  static double _contrast(Color a, Color b) {
    final one = a.computeLuminance(), other = b.computeLuminance();
    return (max(one, other) + 0.05) / (min(one, other) + 0.05);
  }
}
