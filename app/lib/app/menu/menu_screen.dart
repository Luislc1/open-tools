import 'dart:math';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/theme/tokens.dart';
import '../../shared/widgets/pixel_grid.dart';
import '../../shared/widgets/scaled_text.dart';
import '../tool_catalog.dart';

class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key, required this.catalog});

  final ToolCatalog catalog;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final modules = catalog.modules;
    final tools = [
      for (final module in modules)
        _Tool(
          rows: module.icon.rows,
          name: module.name(context),
          description: module.description(context),
          onTap: () => context.push(module.path),
          // Só há destaque invertido enquanto uma única ferramenta está
          // pronta; com várias, todas ficam na cor do texto.
          highlighted: modules.length == 1,
        ),
      for (final tool in catalog.planned)
        _Tool(
          rows: tool.icon.rows,
          name: tool.name(l10n),
          description: l10n.comingSoon,
        ),
    ];

    final width =
        MediaQuery.sizeOf(context).width -
        MediaQuery.paddingOf(context).horizontal;
    final scale = AppTextScale.of(context);
    final word = _longestWordWidth(context, tools);
    // Duas colunas pela regra do desenho e só se nenhuma palavra for partida.
    final half = width / 2 - 2 * AppSizes.screenMargin;
    final columns =
        half < AppSizes.longestToolName * scale ||
            half - AppSizes.divider < word
        ? 1
        : 2;
    // Em uma coluna o ícone fica ao lado do nome, se a maior palavra couber ali.
    // Em tela estreita com fonte grande o desenho sempre o põe acima.
    final side =
        columns == 1 &&
        !(width < AppSizes.narrowScreen &&
            scale >= AppTextScale.singleColumn) &&
        word <=
            width -
                2 * AppSizes.screenMargin -
                AppSizes.menuIcon -
                AppSizes.menuIconGap;
    final rows = (tools.length / columns).ceil();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView.builder(
          padding: EdgeInsets.only(
            top: AppSizes.topMenuAndTools,
            bottom: MediaQuery.paddingOf(context).bottom,
          ),
          itemCount: rows + 2,
          itemBuilder: (context, index) {
            if (index == 0) return const _Brand();
            if (index == rows + 1) {
              // Sem folga embaixo: a lista já termina com a da barra.
              return Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.screenMargin,
                  AppSizes.screenMargin,
                  AppSizes.screenMargin,
                  0,
                ),
                child: Text(
                  l10n.menuFooter,
                  style: AppText.support.copyWith(color: colors.secondary),
                ),
              );
            }
            if (columns == 1) {
              return _ToolCell(tools[index - 1], column: false, side: side);
            }
            final first = (index - 1) * 2;
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _ToolCell(
                      tools[first],
                      column: true,
                      side: false,
                      rightBorder: true,
                    ),
                  ),
                  Expanded(
                    child: first + 1 < tools.length
                        ? _ToolCell(tools[first + 1], column: true, side: false)
                        : const SizedBox(),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Largura da maior palavra do menu, como será desenhada. É o que não pode ser
/// partido.
double _longestWordWidth(BuildContext context, List<_Tool> tools) {
  final scaler = MediaQuery.textScalerOf(context);
  final bold = MediaQuery.boldTextOf(context)
      ? const TextStyle(fontWeight: FontWeight.bold)
      : null;
  final painter = TextPainter(
    textDirection: Directionality.of(context),
    textScaler: scaler,
  );
  var longest = 0.0;
  for (final tool in tools) {
    for (final (text, style) in [
      (tool.name, scaledStyle(AppText.tool, scaler)),
      (tool.description, AppText.caption),
    ]) {
      for (final word in text.split(RegExp(r'\s+'))) {
        painter
          ..text = TextSpan(text: word, style: style.merge(bold))
          ..layout();
        longest = max(longest, painter.width);
      }
    }
  }
  painter.dispose();
  return longest;
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      // A linha de baixo não conta na altura do cabeçalho.
      constraints: const BoxConstraints(
        minHeight: AppSizes.menuHeaderHeight + AppSizes.divider,
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.screenMargin),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: colors.line, width: AppSizes.divider),
        ),
      ),
      alignment: Alignment.centerLeft,
      child: Semantics(
        header: true,
        child: Row(
          children: [
            const PixelGrid(AppGrids.symbol, size: AppSizes.brandSymbol),
            const SizedBox(width: 12),
            // É o logo: não amplia, e encolhe se a tela for estreita demais.
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  AppLocalizations.of(context).appTitle,
                  style: AppText.brand,
                  textScaler: TextScaler.noScaling,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// O que o menu mostra de uma ferramenta, pronta (com [onTap]) ou planejada.
final class _Tool {
  const _Tool({
    required this.rows,
    required this.name,
    required this.description,
    this.onTap,
    this.highlighted = false,
  });

  final List<String> rows;
  final String name;
  final String description;
  final VoidCallback? onTap;
  final bool highlighted;
}

class _ToolCell extends StatelessWidget {
  const _ToolCell(
    this.tool, {
    required this.column,
    required this.side,
    this.rightBorder = false,
  });

  final _Tool tool;

  /// Se o item está na grade de duas colunas.
  final bool column;

  /// Ícone ao lado do nome, em vez de acima.
  final bool side;
  final bool rightBorder;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ready = tool.onTap != null;
    final foreground = tool.highlighted
        ? colors.background
        : ready
        ? colors.ink
        : colors.secondary;
    final line = BorderSide(color: colors.line, width: AppSizes.divider);

    final icon = PixelGrid(
      tool.rows,
      size: AppSizes.menuIcon,
      color: foreground,
    );
    final text = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ScaledText(tool.name, style: AppText.tool.copyWith(color: foreground)),
        const SizedBox(height: 3),
        Text(
          tool.description,
          style: AppText.caption.copyWith(color: foreground),
        ),
      ],
    );

    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border(
          bottom: line,
          right: rightBorder ? line : BorderSide.none,
        ),
      ),
      child: MergeSemantics(
        child: Semantics(
          button: true,
          enabled: ready,
          child: Material(
            color: tool.highlighted ? colors.ink : colors.background,
            child: InkWell(
              onTap: tool.onTap,
              highlightColor: tool.highlighted
                  ? colors.background.withValues(alpha: 0.2)
                  : null,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: column
                      ? AppSizes.menuItemHeight
                      : AppSizes.menuRowHeight,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSizes.screenMargin),
                  child: side
                      ? Row(
                          children: [
                            icon,
                            const SizedBox(width: AppSizes.menuIconGap),
                            Expanded(child: text),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: column
                              ? MainAxisAlignment.spaceBetween
                              : MainAxisAlignment.center,
                          spacing: 12,
                          children: [icon, text],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
