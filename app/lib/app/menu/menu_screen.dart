import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/module/tool_module.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/theme/motion.dart';
import '../../shared/theme/tokens.dart';
import '../../shared/widgets/line_icon.dart';
import '../../shared/widgets/plate.dart';
import '../../shared/widgets/pressable.dart';
import '../../shared/widgets/scaled_text.dart';
import '../../shared/widgets/section_title.dart';
import '../navigation/plate_route.dart';
import '../tool_catalog.dart';
import 'planned_tools.dart';

/// O início: a placa da primeira ferramenta, as outras prontas em placas de
/// contorno e a lista "Em breve".
class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key, required this.catalog});

  final ToolCatalog catalog;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final modules = catalog.modules;
    final planned = catalog.planned;
    final width =
        MediaQuery.sizeOf(context).width -
        MediaQuery.paddingOf(context).horizontal;
    final scale = AppTextScale.of(context);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.only(
            top: AppSizes.topContent,
            bottom: MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            const _Brand(),
            if (modules.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.screenMargin,
                  18,
                  AppSizes.screenMargin,
                  0,
                ),
                child: _ToolPlate(modules.first, width: width),
              ),
            if (modules.length > 1)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.screenMargin,
                  AppPlate.outlineGap,
                  AppSizes.screenMargin,
                  0,
                ),
                child: _Grid(
                  // A conta de tokens.json para o nome maior da placa.
                  columns: (width - 52) / 2 - 38 < 105 * scale ? 1 : 2,
                  spacing: AppPlate.outlineGap,
                  children: [
                    for (final module in modules.skip(1)) _OutlinePlate(module),
                  ],
                ),
              ),
            if (planned.isNotEmpty) ...[
              SectionTitle.large(l10n.comingSoon),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.screenMargin,
                ),
                child: _Grid(
                  columns: (width - 56) / 2 - 36 < 92 * scale ? 1 : 2,
                  columnSpacing: 16,
                  children: [for (final tool in planned) _Planned(tool)],
                ),
              ),
            ],
            // Sem folga embaixo: a lista já termina com a da barra.
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.screenMargin,
                14,
                AppSizes.screenMargin,
                0,
              ),
              child: Text(
                l10n.menuFooter,
                style: AppText.support.copyWith(color: colors.secondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.screenMargin),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.minTouch),
        child: Semantics(
          header: true,
          child: Align(
            alignment: Alignment.centerLeft,
            // É o nome do app: não amplia.
            child: Text(
              AppLocalizations.of(context).appTitle,
              style: AppText.brand,
              textScaler: TextScaler.noScaling,
            ),
          ),
        ),
      ),
    );
  }
}

/// Linhas de até [columns] itens, da mesma altura.
class _Grid extends StatelessWidget {
  const _Grid({
    required this.columns,
    required this.children,
    this.spacing = 0,
    double? columnSpacing,
  }) : columnSpacing = columnSpacing ?? spacing;

  final int columns;
  final double spacing;
  final double columnSpacing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: spacing,
      children: [
        for (var first = 0; first < children.length; first += columns)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: columnSpacing,
              children: [
                for (var i = first; i < first + columns; i++)
                  Expanded(
                    child: i < children.length ? children[i] : const SizedBox(),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// A placa de uma ferramenta pronta. Com atalhos, cada um abre a sua rota; sem
/// eles, a placa inteira abre a ferramenta.
class _ToolPlate extends StatelessWidget {
  const _ToolPlate(this.module, {required this.width});

  /// Abre um atalho, que entra com a placa virando.
  void _open(BuildContext context, ToolShortcut shortcut) {
    final box = context.findRenderObject()! as RenderBox;
    context.push(
      shortcut.path,
      extra: PlateEntry(
        rect: box.localToGlobal(Offset.zero) & box.size,
        face: (_) => _ToolPlate(module, width: width),
        title: AppLocalizations.of(context)
            .createTitle(shortcut.label(context)),
        reduced: reduceMotionOf(context),
      ),
    );
  }

  final ToolModule module;

  /// Da tela.
  final double width;

  @override
  Widget build(BuildContext context) {
    final shortcuts = module.shortcuts;
    final count = shortcuts.length;
    final free =
        width -
        2 * AppSizes.screenMargin -
        AppPlate.padding.horizontal -
        AppPlate.shortcutGap * (count - 1);
    // Todos na mesma linha se cada um tiver 60 por ponto de escala; senão, de
    // dois em dois.
    final columns = count <= 1 || free / count >= 60 * AppTextScale.of(context)
        ? count
        : 2;

    final plate = Plate(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: ScaledText(
              module.name(context),
              style: AppText.plate.copyWith(color: context.colors.onPlate),
              maxScale: AppTextScale.large,
            ),
          ),
          const SizedBox(height: 8),
          Text(module.description(context)),
          if (shortcuts.isNotEmpty) ...[
            const SizedBox(height: 22),
            _Grid(
              columns: columns,
              spacing: AppPlate.shortcutGap,
              children: [
                for (final shortcut in shortcuts)
                  _Shortcut(
                    shortcut,
                    // O contexto é o da placa, que dá o lugar de onde ela sai.
                    onTap: () => _open(context, shortcut),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
    if (shortcuts.isNotEmpty) return plate;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          type: MaterialType.transparency,
          child: Pressable(
            onTap: () => context.push(module.path),
            child: plate,
          ),
        ),
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut(this.shortcut, {required this.onTap});

  final ToolShortcut shortcut;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final large = AppTextScale.of(context) >= AppTextScale.singleColumn;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          color: colors.shortcut,
          borderRadius: BorderRadius.circular(AppRadii.control),
          clipBehavior: Clip.antiAlias,
          child: Pressable(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(
                minHeight: AppPlate.shortcutHeight,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
              alignment: Alignment.center,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 7,
                children: [
                  LineIcon(
                    shortcut.icon,
                    color: colors.onShortcut,
                    size: large ? AppSizes.largeIcon : AppSizes.icon,
                  ),
                  Text(
                    shortcut.label(context),
                    textAlign: TextAlign.center,
                    style: AppText.shortcut.copyWith(color: colors.onShortcut),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Uma ferramenta pronta que não é a da placa: só o contorno.
class _OutlinePlate extends StatelessWidget {
  const _OutlinePlate(this.module);

  final ToolModule module;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final large = AppTextScale.of(context) >= AppTextScale.singleColumn;
    final radius = BorderRadius.circular(AppRadii.plate);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          color: colors.background,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: colors.ink, width: AppSizes.outlineBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: Pressable(
            onTap: () => context.push(module.path),
            child: Container(
              constraints: const BoxConstraints(
                minHeight: AppPlate.outlineMinHeight,
              ),
              padding: const EdgeInsets.all(AppPlate.outlinePadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                spacing: AppPlate.outlineGap,
                children: [
                  LineIcon(
                    module.icon,
                    color: colors.ink,
                    size: large ? AppSizes.largeIcon : AppSizes.icon,
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    spacing: 3,
                    children: [
                      ScaledText(module.name(context), style: AppText.tool),
                      Text(
                        module.description(context),
                        style: AppText.support.copyWith(
                          color: colors.secondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ferramenta ainda sem módulo: ícone e nome em cinza, sem cartão, para não
/// parecer botão.
class _Planned extends StatelessWidget {
  const _Planned(this.tool);

  final PlannedTool tool;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final large = AppTextScale.of(context) >= AppTextScale.singleColumn;
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.comingSoonHeight),
        child: Row(
          spacing: 12,
          children: [
            LineIcon(
              tool.icon,
              color: colors.secondary,
              size: large ? AppSizes.largeIcon : AppSizes.icon,
            ),
            Expanded(
              child: Text(
                tool.name(AppLocalizations.of(context)),
                style: AppText.body.copyWith(color: colors.secondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
