import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Área tocável de botão, opção e atalho: fica mais clara enquanto
/// pressionada. Precisa de um [Material] acima.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.onTap, required this.child});

  /// Sem valor, não responde ao toque.
  final VoidCallback? onTap;
  final Widget child;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;

  @override
  void didUpdateWidget(Pressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onTap == null) _pressed = false;
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: widget.onTap,
      onHighlightChanged: (pressed) => setState(() => _pressed = pressed),
      highlightColor: Colors.transparent,
      child: Opacity(
        opacity: _pressed ? AppMotion.pressedOpacity : 1,
        child: widget.child,
      ),
    );
  }
}
