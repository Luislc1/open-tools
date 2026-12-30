import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/secondary_button.dart';

/// O que está sendo feito, o trilho e Cancelar. Nada se anima.
class OrganizeProgress extends StatelessWidget {
  const OrganizeProgress({
    super.key,
    required this.label,
    this.fraction,
    this.onCancel,
  });

  final String label;

  /// Sem valor, o trilho é tracejado: não dá para medir.
  final double? fraction;

  /// Sem valor, o cancelamento já foi pedido.
  final VoidCallback? onCancel;

  static const _height = 10.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final fraction = this.fraction;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          children: [
            Text(label, style: AppText.bodyStrong.copyWith(color: colors.ink)),
            if (fraction != null)
              Text(
                l10n.pdfOrganizePercent((fraction * 100).floor()),
                style: AppText.body.copyWith(color: colors.secondary),
              ),
          ],
        ),
        ExcludeSemantics(
          child: Container(
            height: _height,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(_height / 2),
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(_height / 2),
              border: Border.all(color: colors.control),
            ),
            child: fraction == null
                ? CustomPaint(painter: _Dashes(colors.ink))
                : FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: fraction,
                    child: ColoredBox(color: colors.ink),
                  ),
          ),
        ),
        if (onCancel case final cancel?)
          SecondaryButton(label: l10n.pdfOrganizeCancel, onPressed: cancel),
      ],
    );
  }
}

class _Dashes extends CustomPainter {
  const _Dashes(this.color);

  final Color color;

  static const _dash = 8.0;
  static const _gap = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var x = 0.0; x < size.width; x += _dash + _gap) {
      canvas.drawRect(Rect.fromLTWH(x, 0, _dash, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(_Dashes old) => old.color != color;
}
