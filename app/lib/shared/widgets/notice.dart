import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'line_icon.dart';

/// Frase sob o conteúdo: confirmação, erro (com ícone, além da cor) ou
/// orientação.
class Notice extends StatelessWidget {
  const Notice.good(this.message, {super.key, this.tight = false, this.live})
    : _kind = _Kind.good,
      title = false;
  const Notice.error(this.message, {super.key, this.tight = false, this.live})
    : _kind = _Kind.error,
      title = false;
  const Notice.neutral(this.message, {super.key, this.live})
    : _kind = _Kind.neutral,
      tight = false,
      title = false;

  /// Erro que abre um bloco, em destaque e sem a margem em volta.
  const Notice.errorTitle(this.message, {super.key, this.live})
    : _kind = _Kind.error,
      tight = false,
      title = true;

  final String message;
  final _Kind _kind;

  /// Mais perto do conteúdo, com o ícone no meio das linhas.
  final bool tight;
  final bool title;

  /// Se o leitor de tela anuncia a frase quando ela aparece ou muda. Sem valor,
  /// só os erros. Quem anuncia por conta própria passa `false`.
  final bool? live;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = switch (_kind) {
      _Kind.good => colors.ink,
      _Kind.error => colors.error,
      _Kind.neutral => colors.secondary,
    };
    final icon = switch (_kind) {
      _Kind.good => LineIcon(LineIcons.check, color: color),
      _Kind.error => CustomPaint(
        size: const Size.square(18),
        painter: _ErrorIconPainter(color, colors.background),
      ),
      _Kind.neutral => null,
    };
    return Semantics(
      container: true,
      liveRegion: live ?? _kind == _Kind.error,
      child: Padding(
        padding: title
            ? EdgeInsets.zero
            : EdgeInsets.fromLTRB(
                AppSizes.screenMargin,
                tight ? 10 : 14,
                AppSizes.screenMargin,
                0,
              ),
        child: Row(
          crossAxisAlignment: _kind == _Kind.error && !tight
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [
            if (icon != null) ...[icon, const SizedBox(width: 10)],
            Expanded(
              child: Text(
                message,
                style: (title ? AppText.bodyStrong : AppText.support).copyWith(
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _Kind { good, error, neutral }

/// Quadrado cheio com a exclamação recortada na cor do fundo.
class _ErrorIconPainter extends CustomPainter {
  const _ErrorIconPainter(this.color, this.background);

  final Color color;
  final Color background;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = color);
    final mark = Paint()..color = background;
    canvas.drawRect(const Rect.fromLTWH(8, 3, 2, 8), mark);
    canvas.drawRect(const Rect.fromLTWH(8, 13, 2, 2), mark);
  }

  @override
  bool shouldRepaint(_ErrorIconPainter old) =>
      old.color != color || old.background != background;
}
