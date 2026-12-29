import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/module/tool_module.dart';
import '../theme/tokens.dart';
import 'line_icon.dart';
import 'pressable.dart';

/// Escolha com borda, com a atual em traço grosso e letra forte. As opções
/// dividem a largura e descem de linha quando o nome não cabe. A margem é de
/// quem usa.
class ChoiceGroup extends StatelessWidget {
  const ChoiceGroup({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelected,
    this.icons,
    this.leadings,
    this.semanticValues,
  }) : assert(icons == null || icons.length == labels.length),
       assert(leadings == null || leadings.length == labels.length),
       assert(semanticValues == null || semanticValues.length == labels.length);

  final List<String> labels;

  /// Sem valor, as opções são ações e nenhuma fica marcada.
  final int? selected;
  final ValueChanged<int> onSelected;

  /// Um por opção, acima do nome. Com fonte grande, ficam duas por linha.
  final List<ToolIcon>? icons;

  /// Um por opção, antes do nome, como uma amostra de cor de 24.
  final List<Widget>? leadings;

  /// O que o leitor de tela diz além do nome.
  final List<String?>? semanticValues;

  static const _padding = 8.0;
  static const _leadingGap = 8.0;

  @override
  Widget build(BuildContext context) {
    final large = AppTextScale.of(context) >= AppTextScale.singleColumn;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final minimums = _minimumWidths(context, width);
        final perLine = icons != null && large ? 2 : labels.length;
        final lines = <List<int>>[];
        var used = 0.0;
        for (var i = 0; i < labels.length; i++) {
          final next = used + AppSizes.choiceGap + minimums[i];
          if (lines.isEmpty || lines.last.length >= perLine || next > width) {
            lines.add([i]);
            used = minimums[i];
          } else {
            lines.last.add(i);
            used = next;
          }
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSizes.choiceGap,
          children: [
            for (final line in lines)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSizes.choiceGap,
                  children: [
                    for (final (i, itemWidth) in _share(line, minimums, width))
                      SizedBox(width: itemWidth, child: _option(context, i)),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  /// A largura de cada nome em letra forte, para nenhuma opção mudar de lugar
  /// quando é escolhida.
  List<double> _minimumWidths(BuildContext context, double width) {
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    final bold = MediaQuery.boldTextOf(context)
        ? const TextStyle(fontWeight: FontWeight.bold)
        : null;
    final leading = leadings == null
        ? 0.0
        : AppSizes.optionSwatch + _leadingGap;
    final result = [
      for (final label in labels)
        () {
          painter
            ..text = TextSpan(text: label, style: _style(true).merge(bold))
            ..layout();
          return min(
            width,
            max(
              AppSizes.minTouch,
              painter.width.ceilToDouble() + leading + 2 * _padding,
            ),
          );
        }(),
    ];
    painter.dispose();
    return result;
  }

  /// Partes iguais; quem precisa de mais fica com o que precisa.
  Iterable<(int, double)> _share(
    List<int> line,
    List<double> minimums,
    double width,
  ) {
    var free = width - AppSizes.choiceGap * (line.length - 1);
    var count = line.length;
    final widest = [...line]
      ..sort((a, b) => minimums[b].compareTo(minimums[a]));
    final fixed = <int>{};
    for (final i in widest) {
      if (minimums[i] <= free / count) break;
      fixed.add(i);
      free -= minimums[i];
      count--;
    }
    return [
      for (final i in line) (i, fixed.contains(i) ? minimums[i] : free / count),
    ];
  }

  TextStyle _style(bool chosen) {
    final base = icons == null ? AppText.body : AppText.shortcut;
    return base.copyWith(
      fontWeight: chosen ? FontWeight.w600 : FontWeight.w400,
    );
  }

  Widget _option(BuildContext context, int index) {
    final colors = context.colors;
    final chosen = index == selected;
    final radius = BorderRadius.circular(AppRadii.control);
    final large = AppTextScale.of(context) >= AppTextScale.singleColumn;
    final icon = icons?[index];
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected == null ? null : chosen,
        value: semanticValues?[index],
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: Pressable(
            onTap: () => onSelected(index),
            child: Container(
              constraints: BoxConstraints(
                minHeight: icon == null
                    ? AppSizes.choiceHeight
                    : AppSizes.iconChoiceHeight,
              ),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(
                horizontal: _padding,
                vertical: 6,
              ),
              // Por cima, para o traço grosso não mudar o tamanho.
              foregroundDecoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(
                  color: chosen ? colors.ink : colors.control,
                  width: chosen
                      ? AppSizes.currentBorder
                      : AppSizes.controlBorder,
                ),
              ),
              child: _content(context, index, icon, chosen, large),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    int index,
    ToolIcon? icon,
    bool chosen,
    bool large,
  ) {
    final colors = context.colors;
    final label = Text(
      labels[index],
      textAlign: TextAlign.center,
      style: _style(chosen).copyWith(color: colors.ink),
    );
    final leading = leadings?[index];
    if (leading != null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        spacing: _leadingGap,
        children: [
          SizedBox.square(
            dimension: AppSizes.optionSwatch,
            child: Center(child: leading),
          ),
          Flexible(child: label),
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 3,
      children: [
        if (icon != null)
          LineIcon(
            icon,
            color: colors.ink,
            size: large ? AppSizes.largeIcon : AppSizes.icon,
          ),
        label,
      ],
    );
  }
}
