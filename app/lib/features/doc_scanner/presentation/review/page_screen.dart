import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/action_area.dart';
import '../../../../shared/widgets/choice_group.dart';
import '../../../../shared/widgets/line_icon.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/pressable.dart';
import '../../../../shared/widgets/privacy_cover.dart';
import '../../domain/scan_page.dart';
import 'page_previews.dart';
import 'review_screen.dart';
import 'review_view_model.dart';
import 'scanner_icons.dart';
import 'scanner_messages.dart';
import 'scanner_widgets.dart';

/// Uma página grande: filtro com prévia, girar, ajustar os cantos e excluir.
class ScannerPageScreen extends StatefulWidget {
  const ScannerPageScreen({
    super.key,
    required this.pageId,
    required this.onAdjustCorners,
  });

  final int pageId;
  final AdjustScanCorners? onAdjustCorners;

  @override
  State<ScannerPageScreen> createState() => _ScannerPageScreenState();
}

class _ScannerPageScreenState extends State<ScannerPageScreen> {
  late int _id = widget.pageId;

  /// "Todas as páginas": cada troca de filtro vale para todas.
  bool _all = false;

  /// A última página vista, para a tela não esvaziar enquanto sai.
  ({ScanPage page, int index, int count})? _last;

  void _go(int offset) {
    final pages = context.read<ScannerViewModel>().pages;
    final index = pages.indexWhere((page) => page.id == _id) + offset;
    if (index < 0 || index >= pages.length) return;
    setState(() => _id = pages[index].id);
  }

  void _choose(ScanFilter filter) {
    final viewModel = context.read<ScannerViewModel>();
    if (!viewModel.setFilter(_id, filter, all: _all)) return;
    _announceFilter(filter);
  }

  void _setScope(bool all) {
    if (all == _all) return;
    setState(() => _all = all);
    final viewModel = context.read<ScannerViewModel>();
    final page = viewModel.session.pageById(_id);
    if (!all || page == null) return;
    viewModel.setFilter(_id, page.filter, all: true);
    _announceFilter(page.filter);
  }

  void _announceFilter(ScanFilter filter) {
    final l10n = AppLocalizations.of(context);
    final name = filterName(l10n, filter);
    announce(
      context,
      _all
          ? l10n.scannerFilterOnAll(
              name,
              context.read<ScannerViewModel>().pages.length,
            )
          : l10n.scannerFilterOnThis(name),
    );
  }

  void _rotate() {
    final viewModel = context.read<ScannerViewModel>();
    if (!viewModel.rotate(_id)) return;
    final degrees = viewModel.session.pageById(_id)!.degrees;
    announce(
      context,
      AppLocalizations.of(context).scannerRotatedDegrees(degrees),
    );
  }

  void _delete() {
    // Um toque duplo não fecha duas telas.
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
    final number = context.read<ScannerViewModel>().delete(_id);
    if (number == null) return;
    announce(context, AppLocalizations.of(context).scannerDeleted(number));
    Navigator.of(context).pop();
  }

  void _adjust() => unawaited(
    context.read<ScannerViewModel>().adjustCorners(
      _id,
      (page) => widget.onAdjustCorners!(context, page),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final viewModel = context.watch<ScannerViewModel>();
    final pages = viewModel.pages;
    final index = pages.indexWhere((page) => page.id == _id);
    if (index >= 0) {
      _last = (page: pages[index], index: index, count: pages.length);
    }
    final (:page, index: position, :count) = _last!;
    final large = AppTextScale.of(context) >= AppTextScale.singleColumn;
    final height = MediaQuery.sizeOf(context).height;
    final previewHeight = min(large ? 240.0 : 340.0, max(180.0, height * 0.36));

    return PrivacyCover(
      active: true,
      child: ScannerBody(
        title: l10n.scannerPageTitle(position + 1, count),
        action: ActionArea(child: _tools(l10n)),
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _large(l10n, viewModel, page, position, previewHeight),
                _navigation(l10n, page, position, count),
                Padding(
                  padding: scannerSide,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 8,
                    children: [
                      Text(
                        l10n.scannerFilter,
                        style: AppText.support.copyWith(
                          color: colors.secondary,
                        ),
                      ),
                      _filters(l10n, viewModel, page),
                      const SizedBox(height: 4),
                      Text(
                        l10n.scannerFilterScope,
                        style: AppText.support.copyWith(
                          color: colors.secondary,
                        ),
                      ),
                      ChoiceGroup(
                        labels: [
                          l10n.scannerScopeThis,
                          l10n.scannerScopeAll(count),
                        ],
                        selected: _all ? 1 : 0,
                        onSelected: (i) => _setScope(i == 1),
                      ),
                    ],
                  ),
                ),
                if (_all)
                  Notice.neutral(
                    l10n.scannerFilterApplied(
                      filterName(l10n, page.filter),
                      count,
                    ),
                    info: true,
                  ),
                Notice.neutral(l10n.scannerOriginalKept, info: true),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _large(
    AppLocalizations l10n,
    ScannerViewModel viewModel,
    ScanPage page,
    int index,
    double height,
  ) {
    final colors = context.colors;
    final message = AppText.support.copyWith(color: colors.secondary);
    return GestureDetector(
      onHorizontalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0;
        if (velocity != 0) _go(velocity < 0 ? 1 : -1);
      },
      child: Container(
        constraints: BoxConstraints.tightFor(height: height),
        padding: scannerSide.copyWith(top: 10, bottom: 4),
        child: Semantics(
          container: true,
          image: true,
          label: l10n.scannerPreviewOf(index + 1),
          child: PagePreview(
            previews: viewModel.previews,
            page: page,
            side: PagePreviews.largeSide,
            loadingChild: Text(l10n.scannerPreviewLoading, style: message),
            failureChild: (view) => SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  Text(
                    view.failure is ScanOutOfMemory
                        ? l10n.scannerPreviewOutOfMemory
                        : l10n.scannerPreviewFailed,
                    textAlign: TextAlign.center,
                    style: message.copyWith(color: colors.error),
                  ),
                  TextButton(
                    onPressed: view.retry,
                    style: TextButton.styleFrom(
                      foregroundColor: colors.ink,
                      minimumSize: const Size.square(AppSizes.minTouch),
                    ),
                    child: Text(l10n.scannerRetry),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _navigation(
    AppLocalizations l10n,
    ScanPage page,
    int index,
    int count,
  ) {
    final colors = context.colors;
    final large = AppTextScale.of(context) >= AppTextScale.singleColumn;
    final name = Text(
      filterName(l10n, page.filter),
      textAlign: TextAlign.center,
      style: AppText.support.copyWith(color: colors.secondary),
    );
    Widget button(int offset, bool visible) {
      final next = offset > 0;
      final children = [
        LineIcon(
          next ? LineIcons.forward : LineIcons.back,
          color: colors.ink,
          size: 20,
        ),
        Text(
          next ? l10n.scannerNext : l10n.scannerPrevious,
          textScaler: MediaQuery.textScalerOf(context)
              .clamp(maxScaleFactor: AppTextScale.large),
          style: AppText.bodyStrong.copyWith(
            color: colors.ink,
            decoration: TextDecoration.underline,
          ),
        ),
      ];
      return Visibility(
        visible: visible,
        maintainSize: true,
        maintainAnimation: true,
        maintainState: true,
        child: Semantics(
          button: true,
          label: next ? l10n.scannerNextPage : l10n.scannerPreviousPage,
          onTap: () => _go(offset),
          excludeSemantics: true,
          child: TextButton(
            onPressed: () => _go(offset),
            style: TextButton.styleFrom(
              foregroundColor: colors.ink,
              minimumSize: const Size.square(AppSizes.minTouch),
              padding: const EdgeInsets.symmetric(horizontal: 4),
            ),
            // Encolhe em vez de partir a palavra.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: next ? [...children.reversed] : children,
              ),
            ),
          ),
        ),
      );
    }

    Widget side(int offset, bool visible) => Expanded(
      child: Align(
        alignment: offset < 0 ? Alignment.centerLeft : Alignment.centerRight,
        child: button(offset, visible),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Com fonte grande, o nome vai numa linha própria, no alto.
          if (large) name,
          Row(
            children: [
              side(-1, index > 0),
              if (!large) name,
              side(1, index < count - 1),
            ],
          ),
        ],
      ),
    );
  }

  /// Quatro por linha se "Original" couber; senão, dois.
  Widget _filters(
    AppLocalizations l10n,
    ScannerViewModel viewModel,
    ScanPage page,
  ) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = 8.0;
      final scale = AppTextScale.of(context);
      final columns = (constraints.maxWidth - 24) / 4 - 12 < 56 * scale ? 2 : 4;
      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final filter in ScanFilter.values)
            SizedBox(
              width: width,
              child: _FilterOption(
                label: filterName(l10n, filter),
                chosen: filter == page.filter,
                preview: PagePreview(
                  previews: viewModel.previews,
                  page: page.copyWith(filter: filter),
                  side: PagePreviews.chipSide,
                ),
                onTap: () => _choose(filter),
              ),
            ),
        ],
      );
    },
  );

  Widget _tools(AppLocalizations l10n) {
    final number = (_last?.index ?? 0) + 1;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSizes.choiceGap,
        children: [
          Expanded(
            child: IconOutlineButton(
              icon: rotateIcon,
              label: l10n.scannerRotate,
              below: true,
              onPressed: _rotate,
            ),
          ),
          if (widget.onAdjustCorners != null)
            Expanded(
              child: IconOutlineButton(
                icon: cornersIcon,
                label: l10n.scannerCorners,
                semanticLabel: l10n.scannerAdjustCorners,
                below: true,
                onPressed: _adjust,
              ),
            ),
          Expanded(
            child: IconOutlineButton(
              icon: deleteIcon,
              label: l10n.scannerDelete,
              semanticLabel: l10n.scannerDeletePage(number),
              below: true,
              onPressed: _delete,
            ),
          ),
        ],
      ),
    );
  }
}

/// Um filtro com a página desenhada nele. O atual tem traço grosso, letra forte
/// e o visto.
class _FilterOption extends StatelessWidget {
  const _FilterOption({
    required this.label,
    required this.chosen,
    required this.preview,
    required this.onTap,
  });

  final String label;
  final bool chosen;
  final Widget preview;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final radius = BorderRadius.circular(AppRadii.control);
    return Semantics(
      container: true,
      button: true,
      selected: chosen,
      inMutuallyExclusiveGroup: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSizes.minTouch),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          // Por cima, para o traço grosso não mudar o tamanho.
          foregroundDecoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: chosen ? colors.ink : colors.control,
              width: chosen ? AppSizes.currentBorder : AppSizes.controlBorder,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Stack(
                alignment: Alignment.topRight,
                children: [
                  SizedBox(width: double.infinity, height: 64, child: preview),
                  if (chosen)
                    LineIcon(LineIcons.ok, color: colors.ink, size: 20),
                ],
              ),
              Text(
                label,
                textAlign: TextAlign.center,
                style: AppText.support.copyWith(
                  color: colors.ink,
                  fontWeight: chosen ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
