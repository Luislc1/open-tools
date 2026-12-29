import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Abas de texto, com a atual sublinhada. Quebram linha com fonte grande.
class TextTabs extends StatelessWidget {
  const TextTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelected,
    this.together = false,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;

  /// Juntas à esquerda e todas na cor do texto, como em "Aparência". Sem isso,
  /// ocupam a largura toda, com as outras em cinza.
  final bool together;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final start =
        together || AppTextScale.of(context) >= AppTextScale.singleColumn;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSizes.screenMargin),
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: colors.line, width: AppSizes.divider),
        ),
      ),
      child: Wrap(
        alignment: start ? WrapAlignment.start : WrapAlignment.spaceBetween,
        spacing: start ? 32 : 0,
        children: [
          for (final (index, label) in labels.indexed)
            MergeSemantics(
              child: Semantics(
                button: true,
                selected: index == selected,
                child: InkWell(
                  onTap: () => onSelected(index),
                  child: Container(
                    constraints: const BoxConstraints(
                      minHeight: AppSizes.tabHeight,
                      minWidth: AppSizes.minTouch,
                    ),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: index == selected
                              ? colors.ink
                              : Colors.transparent,
                          width: AppSizes.selectedTabBorder,
                        ),
                      ),
                    ),
                    // `widthFactor` para a aba ficar na largura do texto.
                    child: Center(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: Text(
                        label,
                        style: AppText.body.copyWith(
                          fontWeight: index == selected
                              ? AppText.header.fontWeight
                              : null,
                          color: index == selected || together
                              ? colors.ink
                              : colors.secondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
