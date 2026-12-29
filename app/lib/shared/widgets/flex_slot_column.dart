import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Uma coluna dentro de uma rolagem em que um dos filhos ocupa o que sobra da
/// área visível, entre [slotMin] e [slotMax]. Sem sobra, ele fica no mínimo e a
/// tela rola. Os filhos têm a largura da coluna.
class FlexSlotColumn extends MultiChildRenderObjectWidget {
  const FlexSlotColumn({
    super.key,
    required this.viewport,
    required this.slot,
    required this.slotMin,
    required this.slotMax,
    required super.children,
  });

  /// A altura visível.
  final double viewport;

  /// A posição, em [children], do filho que se ajusta.
  final int slot;
  final double slotMin;
  final double slotMax;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderFlexSlotColumn(viewport, slot, slotMin, slotMax);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderFlexSlotColumn)
      ..viewport = viewport
      ..slot = slot
      ..slotMin = slotMin
      ..slotMax = slotMax;
  }
}

class _SlotParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderFlexSlotColumn extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _SlotParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _SlotParentData> {
  _RenderFlexSlotColumn(
    this._viewport,
    this._slot,
    this._slotMin,
    this._slotMax,
  );

  double _viewport;
  set viewport(double value) {
    if (value == _viewport) return;
    _viewport = value;
    markNeedsLayout();
  }

  int _slot;
  set slot(int value) {
    if (value == _slot) return;
    _slot = value;
    markNeedsLayout();
  }

  double _slotMin;
  set slotMin(double value) {
    if (value == _slotMin) return;
    _slotMin = value;
    markNeedsLayout();
  }

  double _slotMax;
  set slotMax(double value) {
    if (value == _slotMax) return;
    _slotMax = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _SlotParentData) {
      child.parentData = _SlotParentData();
    }
  }

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final children = getChildrenAsList();
    var others = 0.0;
    for (final (index, child) in children.indexed) {
      if (index == _slot) continue;
      child.layout(BoxConstraints.tightFor(width: width), parentUsesSize: true);
      others += child.size.height;
    }
    children[_slot].layout(
      BoxConstraints.tightFor(
        width: width,
        height: max(_slotMin, min(_slotMax, _viewport - others)),
      ),
      parentUsesSize: true,
    );
    var top = 0.0;
    for (final child in children) {
      (child.parentData! as _SlotParentData).offset = Offset(0, top);
      top += child.size.height;
    }
    size = constraints.constrain(Size(width, top));
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}
