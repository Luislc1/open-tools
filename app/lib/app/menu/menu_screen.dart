import 'dart:math' as math;

import 'package:flutter/semantics.dart';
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
import '../../shared/widgets/notice.dart';
import '../navigation/plate_route.dart';
import '../settings/favorites_preference.dart';
import '../theme/plate_color.dart';
import '../tool_catalog.dart';
import 'favorites_view_model.dart';
import 'planned_tools.dart';
import 'sliding_column.dart';

/// O início: uma placa por ferramenta pronta, com as favoritas no topo, e a
/// lista "Em breve".
class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key, required this.catalog, this.favorites});

  final ToolCatalog catalog;

  /// Sem valor, `shared_preferences`.
  final FavoritesPreference? favorites;

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  late final _favorites = FavoritesViewModel(
    widget.favorites ?? SharedPreferencesFavoritesPreference(),
  );

  @override
  void initState() {
    super.initState();
    _favorites.load();
  }

  @override
  void dispose() {
    _favorites.dispose();
    super.dispose();
  }

  Future<void> _toggle(ToolModule module) async {
    final l10n = AppLocalizations.of(context);
    final name = module.name(context);
    final view = View.of(context);
    final direction = Directionality.of(context);
    // O da lista, que continua rolando ao toque na barra de status.
    final scroll = PrimaryScrollController.maybeOf(context);
    final favorite = await _favorites.toggle(module.id);
    if (!mounted) return;
    var message = favorite
        ? l10n.favoriteAdded(name)
        : l10n.favoriteRemoved(name);
    if (_favorites.saveFailed) {
      message = '$message. ${l10n.favoritesNotSaved}';
      _showTop(scroll);
    }
    await SemanticsService.sendAnnouncement(view, message, direction);
  }

  /// O aviso de falha fica no alto: a tela rola até ele.
  void _showTop(ScrollController? scroll) {
    if (scroll == null || !scroll.hasClients || scroll.offset <= 0) return;
    if (reduceMotionOf(context)) {
      scroll.jumpTo(0);
    } else {
      scroll.animateTo(
        0,
        duration: AppMotion.barMarker,
        curve: AppMotion.barMarkerCurve,
      );
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _favorites,
    builder: (context, _) => _menu(context),
  );

  Widget _menu(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final modules = _favorites.ordered(widget.catalog.modules);
    final planned = widget.catalog.planned;
    // Com uma ferramenta só, não há o que pôr no topo (RF-14).
    final starred = modules.length > 1;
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
            // Um item só: separados, a lista preguiçosa esquece a altura do
            // aviso e a rolagem até ele para no meio.
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Sem isto, o nó do nome engole o aviso e as placas.
                Semantics(container: true, child: const _Brand()),
                // O lugar existe sempre, para as placas não serem recriadas.
                // Quem anuncia é [_toggle].
                _favorites.saveFailed
                    ? Notice.error(l10n.favoritesNotSaved, live: false)
                    : const SizedBox.shrink(),
                if (modules.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSizes.screenMargin,
                      18,
                      AppSizes.screenMargin,
                      0,
                    ),
                    child: SlidingColumn(
                      ids: [for (final module in modules) module.id],
                      changes: _favorites.changes,
                      spacing: AppPlate.outlineGap,
                      children: [
                        for (final module in modules)
                          // O leitor de tela não junta o texto de duas placas.
                          Semantics(
                            container: true,
                            explicitChildNodes: true,
                            child: _ToolPlate(
                              module,
                              width: width,
                              favorite: starred
                                  ? _favorites.isFavorite(module.id)
                                  : null,
                              onFavorite: () => _toggle(module),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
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
  const _ToolPlate(
    this.module, {
    required this.width,
    required this.favorite,
    required this.onFavorite,
  });

  /// Abre um atalho, que entra com a placa virando.
  void _open(BuildContext context, ToolShortcut shortcut) {
    final box = context.findRenderObject()! as RenderBox;
    context.push(
      shortcut.path,
      extra: PlateEntry(
        rect: box.localToGlobal(Offset.zero) & box.size,
        face: (_) => _ToolPlate(
          module,
          width: width,
          favorite: favorite,
          onFavorite: onFavorite,
        ),
        title:
            shortcut.title?.call(context) ??
            AppLocalizations.of(context).createTitle(shortcut.label(context)),
        reduced: reduceMotionOf(context),
        color: module.plateColor(context),
      ),
    );
  }

  final ToolModule module;

  /// Da tela.
  final double width;

  /// Sem valor, a placa não tem estrela.
  final bool? favorite;
  final VoidCallback onFavorite;

  /// A estrela: o toque de 48, puxado para o canto.
  static const _starRaise = 12.0;
  static const _starBleed = 14.0;
  static const _starGap = 8.0;

  /// A largura por ponto de escala de um atalho que não pede a sua.
  static const _shortcutWidth = 60.0;

  @override
  Widget build(BuildContext context) {
    final shortcuts = module.shortcuts;
    final count = shortcuts.length;
    final inside =
        width - 2 * AppSizes.screenMargin - AppPlate.padding.horizontal;
    double each(int columns) =>
        (inside - AppPlate.shortcutGap * (columns - 1)) / columns;
    // O maior pedido vale para a placa toda.
    var asked = false;
    var widest = _shortcutWidth;
    for (final shortcut in shortcuts) {
      final minWidth = shortcut.minWidth;
      if (minWidth == null) continue;
      asked = true;
      widest = math.max(widest, minWidth);
    }
    final needed = widest * AppTextScale.of(context);
    // Todos na mesma linha se couberem; senão, de dois em dois, e em uma
    // coluna quando a placa pede largura e nem dois cabem.
    final columns = count <= 1 || each(count) >= needed
        ? count
        : asked && each(2) < needed
        ? 1
        : 2;

    final l10n = AppLocalizations.of(context);
    final name = module.name(context);
    final starred = favorite != null;
    // A mesma ação da estrela, oferecida pela própria placa ao leitor de tela.
    final actions = <CustomSemanticsAction, VoidCallback>{
      if (starred)
        CustomSemanticsAction(
          label: favorite!
              ? l10n.unfavoriteTool(name)
              : l10n.favoriteTool(name),
        ): onFavorite,
    };
    final title = ScaledText(
      name,
      style: AppText.plate.copyWith(color: context.colors.onPlate),
      maxScale: AppTextScale.large,
    );

    // Se a maior palavra do nome não couber ao lado da estrela, o texto passa
    // para baixo dela, sem partir a palavra.
    const beside = AppSizes.minTouch - _starBleed + _starGap;
    final below =
        starred &&
        _longestWord(context, name) >
            width -
                2 * AppSizes.screenMargin -
                AppPlate.padding.horizontal -
                beside;

    final plate = Plate(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // O lugar da estrela fica livre de texto.
          Padding(
            padding: EdgeInsets.only(
              top: below ? AppSizes.minTouch - _starRaise : 0,
              right: starred && !below ? beside : 0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                MergeSemantics(
                  child: Semantics(
                    header: true,
                    // Sem atalhos, quem leva a ação é a placa inteira.
                    customSemanticsActions: shortcuts.isEmpty ? null : actions,
                    child: title,
                  ),
                ),
                Text(module.description(context)),
              ],
            ),
          ),
          if (shortcuts.isNotEmpty) ...[
            const SizedBox(height: 22),
            _Grid(
              columns: columns,
              spacing: AppPlate.shortcutGap,
              children: [
                for (final shortcut in shortcuts)
                  _Shortcut(
                    shortcut,
                    wide: columns == 1 && count > 1,
                    // O contexto é o da placa, que dá o lugar de onde ela sai.
                    onTap: () => _open(context, shortcut),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
    final colored = PlateColor(color: module.plateColor(context), child: plate);
    final face = shortcuts.isNotEmpty
        ? colored
        : MergeSemantics(
            child: Semantics(
              button: true,
              customSemanticsActions: actions,
              child: Pressable(
                onTap: () => context.push(module.path),
                child: colored,
              ),
            ),
          );
    if (!starred) return face;
    // Por cima, e fora da placa: o toque na estrela não abre a ferramenta.
    return Stack(
      fit: StackFit.passthrough,
      children: [
        face,
        Positioned(
          top: AppPlate.padding.top - _starRaise,
          right: AppPlate.padding.right - _starBleed,
          child: _FavoriteStar(
            name: name,
            favorite: favorite!,
            onTap: onFavorite,
          ),
        ),
      ],
    );
  }

  static double _longestWord(BuildContext context, String name) {
    final scaler = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: AppTextScale.large);
    final painter = TextPainter(
      text: TextSpan(text: name, style: scaledStyle(AppText.plate, scaler)),
      textDirection: Directionality.of(context),
      textScaler: scaler,
    )..layout();
    final width = painter.minIntrinsicWidth;
    painter.dispose();
    return width;
  }
}

/// A estrela da placa: marcada, fica cheia, e não só muda de cor.
class _FavoriteStar extends StatelessWidget {
  const _FavoriteStar({
    required this.name,
    required this.favorite,
    required this.onTap,
  });

  static const _path =
      'M12 3.3l2.7 5.6 6.1.8-4.4 4.3 1.1 6.1-5.5-2.9-5.5 2.9 1.1-6.1'
      '-4.4-4.3 6.1-.8z';
  static const _outline = ToolIcon([IconPath(_path)]);
  static const _filled = ToolIcon([IconPath(_path, filled: true)]);

  final String name;
  final bool favorite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final large = AppTextScale.of(context) >= AppTextScale.singleColumn;
    return Semantics(
      container: true,
      button: true,
      selected: favorite,
      label: AppLocalizations.of(context).favoriteTool(name),
      onTap: onTap,
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        child: SizedBox.square(
          dimension: AppSizes.minTouch,
          child: Center(
            child: LineIcon(
              favorite ? _filled : _outline,
              color: context.colors.onPlate,
              size: large ? AppSizes.largeIcon : AppSizes.icon,
            ),
          ),
        ),
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut(this.shortcut, {required this.onTap, required this.wide});

  final ToolShortcut shortcut;
  final VoidCallback onTap;

  /// Sozinho na linha: o ícone vai ao lado do nome.
  final bool wide;

  static const _wideHeight = 56.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final large = AppTextScale.of(context) >= AppTextScale.singleColumn;
    final spoken = (shortcut.semanticLabel ?? shortcut.title)?.call(context);
    final icon = LineIcon(
      shortcut.icon,
      color: colors.onShortcut,
      size: large ? AppSizes.largeIcon : AppSizes.icon,
    );
    final label = Text(
      shortcut.label(context),
      textAlign: wide ? TextAlign.start : TextAlign.center,
      style: AppText.shortcut.copyWith(color: colors.onShortcut),
    );
    return MergeSemantics(
      child: Semantics(
        button: true,
        // Com rótulo ou título, o leitor de tela o diz no lugar do nome curto.
        label: spoken,
        excludeSemantics: spoken != null,
        onTap: spoken == null ? null : onTap,
        child: Pressable(
          color: colors.shortcut,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.control),
          ),
          onTap: onTap,
          child: Container(
            constraints: BoxConstraints(
              minHeight: wide ? _wideHeight : AppPlate.shortcutHeight,
            ),
            padding: wide
                ? const EdgeInsets.symmetric(horizontal: 16, vertical: 8)
                : const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
            alignment: wide ? Alignment.centerLeft : Alignment.center,
            child: wide
                ? Row(
                    spacing: 14,
                    children: [
                      icon,
                      Expanded(child: label),
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 7,
                    children: [icon, label],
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
