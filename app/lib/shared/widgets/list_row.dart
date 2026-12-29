import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'line_icon.dart';

/// Linha de lista, separada por uma linha embaixo: rótulo, valor opcional e,
/// quando abre outra tela, a seta.
class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    required this.label,
    this.value,
    this.trailing,
    this.onTap,
    this.opens = false,
  });

  final String label;
  final String? value;

  /// Controle no fim da linha, como uma chave.
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool opens;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final large = AppTextScale.of(context) >= AppTextScale.singleColumn;
    return MergeSemantics(
      child: Semantics(
        button: onTap != null,
        child: InkWell(
          onTap: onTap,
          child: Container(
            margin: const EdgeInsets.symmetric(
              horizontal: AppSizes.screenMargin,
            ),
            constraints: const BoxConstraints(
              minHeight: AppSizes.listRowHeight,
            ),
            padding: EdgeInsets.symmetric(vertical: large ? 6 : 0),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: colors.line, width: AppSizes.divider),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 16,
                    children: [
                      Text(label),
                      if (value != null)
                        Text(value!, style: TextStyle(color: colors.secondary)),
                    ],
                  ),
                ),
                if (trailing != null) ...[const SizedBox(width: 16), trailing!],
                if (opens) ...[
                  const SizedBox(width: 16),
                  LineIcon(
                    LineIcons.forward,
                    color: colors.secondary,
                    size: 20,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
