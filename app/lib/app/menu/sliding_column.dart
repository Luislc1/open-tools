import 'package:material_ui/material_ui.dart';

import '../../shared/theme/motion.dart';
import '../../shared/theme/tokens.dart';

/// Uma coluna em que cada item, ao trocar de lugar, desliza até o novo. Só
/// quando [changes] muda, e nunca com "Reduzir Movimento".
class SlidingColumn extends StatefulWidget {
  const SlidingColumn({
    super.key,
    required this.ids,
    required this.children,
    required this.changes,
    this.spacing = 0,
  });

  /// Um por item de [children], na mesma ordem.
  final List<String> ids;
  final List<Widget> children;
  final int changes;
  final double spacing;

  @override
  State<SlidingColumn> createState() => _SlidingColumnState();
}

class _SlidingColumnState extends State<SlidingColumn>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: AppMotion.barMarker,
    value: 1,
  );
  final _keys = <String, GlobalKey>{};

  /// De onde cada item vem, em relação ao lugar novo.
  var _from = <String, double>{};

  double _offset(String id) =>
      (_from[id] ?? 0) *
      (1 - AppMotion.barMarkerCurve.transform(_controller.value));

  @override
  void didUpdateWidget(SlidingColumn oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.changes == widget.changes) return;
    if (reduceMotionOf(context)) {
      _from = {};
      _controller.value = 1;
      return;
    }
    // Trocar de lugar não muda a altura de ninguém: as alturas de antes dão
    // os lugares de antes e os de depois.
    final heights = {
      for (final id in oldWidget.ids)
        id:
            (_keys[id]?.currentContext?.findRenderObject() as RenderBox?)
                ?.size
                .height ??
            0.0,
    };
    Map<String, double> tops(List<String> ids) {
      var top = 0.0;
      final result = <String, double>{};
      for (final id in ids) {
        result[id] = top;
        top += (heights[id] ?? 0) + widget.spacing;
      }
      return result;
    }

    final before = tops(oldWidget.ids);
    final after = tops(widget.ids);
    _from = {
      for (final id in widget.ids)
        if (before[id] case final top?) id: top + _offset(id) - after[id]!,
    };
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: widget.spacing,
      children: [
        for (final (index, id) in widget.ids.indexed)
          AnimatedBuilder(
            // A chave global leva o item, com o foco, até o lugar novo.
            key: _keys.putIfAbsent(id, GlobalKey.new),
            animation: _controller,
            builder: (context, child) => Transform.translate(
              offset: Offset(0, _offset(id)),
              child: child,
            ),
            child: widget.children[index],
          ),
      ],
    );
  }
}
