import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Botão, opção e atalho: a face e o que está nela ficam mais claros, juntos,
/// enquanto pressionados.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.onTap,
    required this.child,
    this.color,
    this.shape,
  });

  /// Sem valor, não responde ao toque.
  final VoidCallback? onTap;
  final Widget child;

  /// A cor da face. Sem valor, o que está atrás aparece.
  final Color? color;

  /// O contorno da face, que também recorta o conteúdo.
  final ShapeBorder? shape;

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

  /// Ao desligar com o dedo em cima, o [InkWell] avisa durante a construção:
  /// nesse caso o estado já foi limpo em [didUpdateWidget].
  void _highlight(bool pressed) {
    if (widget.onTap == null) return;
    setState(() => _pressed = pressed);
  }

  @override
  Widget build(BuildContext context) {
    // A opacidade fica por fora do Material, que é quem pinta a face.
    return Opacity(
      opacity: _pressed ? AppMotion.pressedOpacity : 1,
      child: Material(
        type: widget.color == null
            ? MaterialType.transparency
            : MaterialType.canvas,
        color: widget.color,
        shape: widget.shape,
        clipBehavior: widget.shape == null ? Clip.none : Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          onHighlightChanged: _highlight,
          highlightColor: Colors.transparent,
          child: widget.child,
        ),
      ),
    );
  }
}
