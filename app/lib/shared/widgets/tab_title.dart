import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'scaled_text.dart';

/// Título grande de uma aba, com uma ação opcional alinhada pela linha de base,
/// que desce de linha quando não cabe ao lado.
class TabTitle extends StatelessWidget {
  const TabTitle(this.title, {super.key, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.screenMargin),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.minTouch),
        child: _TitleRow(
          title: Semantics(
            header: true,
            child: ScaledText(
              title,
              style: AppText.title,
              maxScale: AppTextScale.large,
            ),
          ),
          action: action,
        ),
      ),
    );
  }
}

enum _Slot { title, action }

/// O `Wrap` não alinha pela linha de base, e o `Row` não quebra linha.
class _TitleRow extends SlottedMultiChildRenderObjectWidget<_Slot, RenderBox> {
  const _TitleRow({required this.title, this.action});

  final Widget title;
  final Widget? action;

  @override
  Iterable<_Slot> get slots => _Slot.values;

  @override
  Widget? childForSlot(_Slot slot) => switch (slot) {
    _Slot.title => title,
    _Slot.action => action,
  };

  @override
  _RenderTitleRow createRenderObject(BuildContext context) => _RenderTitleRow();
}

class _RenderTitleRow extends RenderBox
    with SlottedContainerRenderObjectMixin<_Slot, RenderBox> {
  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final loose = BoxConstraints(maxWidth: width);
    final title = childForSlot(_Slot.title)!
      ..layout(loose, parentUsesSize: true);
    final action = childForSlot(_Slot.action)
      ?..layout(loose, parentUsesSize: true);

    var titleAt = Offset.zero;
    var actionAt = Offset.zero;
    var height = title.size.height;
    if (action != null) {
      if (title.size.width + action.size.width <= width) {
        final titleBase = title.getDistanceToBaseline(TextBaseline.alphabetic)!;
        final actionBase =
            action.getDistanceToBaseline(TextBaseline.alphabetic) ??
            action.size.height;
        final base = max(titleBase, actionBase);
        titleAt = Offset(0, base - titleBase);
        actionAt = Offset(width - action.size.width, base - actionBase);
        height = max(
          titleAt.dy + title.size.height,
          actionAt.dy + action.size.height,
        );
      } else {
        actionAt = Offset(0, height);
        height += action.size.height;
      }
    }
    (title.parentData! as BoxParentData).offset = titleAt;
    if (action != null) {
      (action.parentData! as BoxParentData).offset = actionAt;
    }
    size = constraints.constrain(Size(width, height));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final child in children) {
      context.paintChild(
        child,
        offset + (child.parentData! as BoxParentData).offset,
      );
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final child in children) {
      final hit = result.addWithPaintOffset(
        offset: (child.parentData! as BoxParentData).offset,
        position: position,
        hitTest: (result, transformed) =>
            child.hitTest(result, position: transformed),
      );
      if (hit) return true;
    }
    return false;
  }
}
