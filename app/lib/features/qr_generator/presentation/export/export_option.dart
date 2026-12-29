import 'package:material_ui/material_ui.dart';

import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/line_icon.dart';
import '../../../../shared/widgets/pressable.dart';

/// Uma opção de exportação: a atual tem borda grossa, letra forte e um visto.
class ExportOption extends StatelessWidget {
  const ExportOption({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.detail,
  });

  final String label;
  final String? detail;
  final bool selected;
  final VoidCallback? onTap;

  static const _mark = 22.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = AppText.body.copyWith(
      color: colors.ink,
      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
    );
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        child: Pressable(
          onTap: onTap,
          child: Container(
            constraints: BoxConstraints(
              minHeight: detail == null
                  ? AppSizes.choiceHeight
                  : AppSizes.iconChoiceHeight,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            // Por cima, para o traço grosso não mudar o tamanho.
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.control),
              border: Border.all(
                color: selected ? colors.ink : colors.control,
                width: selected
                    ? AppSizes.currentBorder
                    : AppSizes.controlBorder,
              ),
            ),
            child: Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: style),
                      if (detail != null)
                        Text(
                          detail!,
                          style: AppText.support.copyWith(
                            color: colors.secondary,
                          ),
                        ),
                    ],
                  ),
                ),
                SizedBox.square(
                  dimension: _mark,
                  child: selected
                      ? LineIcon(
                          LineIcons.ok,
                          color: colors.ink,
                          size: _mark,
                          fill: colors.background,
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
