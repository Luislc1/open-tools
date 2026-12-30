import 'dart:math';

import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/tokens.dart';
import '../../domain/scan_page.dart';
import 'page_previews.dart';
import 'scanner_messages.dart';
import 'scanner_widgets.dart';

/// O que se faz com uma página da grade.
abstract interface class ReviewPageActions {
  void open(int id);
  void move(int id, int to);
  void rotate(int id);
  void delete(int id);
  void dragStarted(BuildContext page);
  void dragUpdated(Offset position);
  void dragEnded();
}

const _spacing = 12.0;
const _rowSpacing = 16.0;

/// As páginas, montadas só quando aparecem. Segurar e arrastar muda a ordem.
class ReviewGrid extends StatelessWidget {
  const ReviewGrid({
    super.key,
    required this.pages,
    required this.needsAdjust,
    required this.previews,
    required this.actions,
    required this.onAdjust,
  });

  final List<ScanPage> pages;
  final bool Function(ScanPage page) needsAdjust;
  final PagePreviews previews;
  final ReviewPageActions actions;

  /// Sem valor, não há tela de cantos.
  final ValueChanged<int>? onAdjust;

  @override
  Widget build(BuildContext context) {
    final large = AppTextScale.of(context) >= AppTextScale.singleColumn;
    // Sempre duas linhas: o nome do filtro pode descer.
    final label =
        MediaQuery.textScalerOf(context).scale(AppText.support.fontSize!) *
        AppText.support.height! *
        2;
    final tag = pages.any(needsAdjust) ? label / 2 + 4 : 0.0;
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.screenMargin,
        10,
        AppSizes.screenMargin,
        8,
      ),
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) {
          // Miniaturas de pelo menos 96, e nunca menos de duas colunas.
          final columns = max(
            2,
            (constraints.crossAxisExtent + _spacing) ~/
                ((large ? 140 : 96) + _spacing),
          );
          final width =
              (constraints.crossAxisExtent - _spacing * (columns - 1)) /
              columns;
          final preview = width * 4 / 3;
          return SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: _spacing,
              mainAxisSpacing: _rowSpacing,
              mainAxisExtent:
                  preview + 4 + label.ceilToDouble() + tag.ceilToDouble() + 2,
            ),
            itemCount: pages.length,
            // A célula acompanha a página, e com ela o foco do VoiceOver.
            findChildIndexCallback: (key) {
              final id = (key as ValueKey<int>).value;
              final index = pages.indexWhere((page) => page.id == id);
              return index < 0 ? null : index;
            },
            itemBuilder: (context, index) => _PageCell(
              key: ValueKey(pages[index].id),
              page: pages[index],
              index: index,
              count: pages.length,
              needsAdjust: needsAdjust(pages[index]),
              previewSize: Size(width, preview),
              previews: previews,
              actions: actions,
              onAdjust: onAdjust,
            ),
          );
        },
      ),
    );
  }
}

class _PageCell extends StatefulWidget {
  const _PageCell({
    super.key,
    required this.page,
    required this.index,
    required this.count,
    required this.needsAdjust,
    required this.previewSize,
    required this.previews,
    required this.actions,
    required this.onAdjust,
  });

  final ScanPage page;
  final int index;
  final int count;
  final bool needsAdjust;
  final Size previewSize;
  final PagePreviews previews;
  final ReviewPageActions actions;
  final ValueChanged<int>? onAdjust;

  @override
  State<_PageCell> createState() => _PageCellState();
}

class _PageCellState extends State<_PageCell>
    with AutomaticKeepAliveClientMixin {
  bool _dragging = false;

  /// Arrastando, a célula não é desmontada ao sair da tela.
  @override
  bool get wantKeepAlive => _dragging;

  void _setDragging(bool dragging) {
    if (!mounted) return;
    setState(() => _dragging = dragging);
    updateKeepAlive();
  }

  void _dragEnded() {
    widget.actions.dragEnded();
    _setDragging(false);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final page = widget.page;
    final ScanPage(:id, :degrees) = page;
    final index = widget.index;
    final actions = widget.actions;
    final filter = filterName(l10n, page.filter);
    final adjust = widget.onAdjust;
    return Semantics(
      container: true,
      button: true,
      label: [
        l10n.scannerPageLabel(index + 1, widget.count, filter),
        if (degrees != 0) l10n.scannerRotatedDegrees(degrees),
        if (widget.needsAdjust) l10n.scannerSheetNotFound,
        l10n.scannerTapToEdit,
      ].join('. '),
      onTap: () => actions.open(id),
      customSemanticsActions: {
        if (index > 0)
          CustomSemanticsAction(label: l10n.scannerMoveEarlier): () =>
              actions.move(id, index - 1),
        if (index < widget.count - 1)
          CustomSemanticsAction(label: l10n.scannerMoveLater): () =>
              actions.move(id, index + 1),
        CustomSemanticsAction(label: l10n.scannerRotate): () =>
            actions.rotate(id),
        if (adjust != null)
          CustomSemanticsAction(label: l10n.scannerAdjustCorners): () =>
              adjust(id),
        CustomSemanticsAction(label: l10n.scannerDelete): () =>
            actions.delete(id),
      },
      child: ExcludeSemantics(
        child: DragTarget<int>(
          onWillAcceptWithDetails: (details) => details.data != id,
          onAcceptWithDetails: (details) => actions.move(details.data, index),
          // A legenda também abre a página.
          builder: (context, candidates, _) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => actions.open(id),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 4,
              children: [
                LongPressDraggable<int>(
                  data: id,
                  delay: const Duration(milliseconds: 400),
                  onDragStarted: () {
                    _setDragging(true);
                    actions.dragStarted(context);
                  },
                  onDragUpdate: (details) =>
                      actions.dragUpdated(details.globalPosition),
                  // Chamados mesmo com a célula já desmontada.
                  onDragCompleted: _dragEnded,
                  onDraggableCanceled: (_, _) => _dragEnded(),
                  feedback: _Feedback(
                    size: widget.previewSize,
                    label: '${index + 1}',
                  ),
                  child: _preview(
                    colors,
                    marked: candidates.isNotEmpty || _dragging,
                  ),
                ),
                Text(
                  l10n.scannerPageCaption(index + 1, filter),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.support.copyWith(color: colors.secondary),
                ),
                if (widget.needsAdjust)
                  Text(
                    l10n.scannerAdjustTag,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    style: AppText.support.copyWith(
                      color: colors.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _preview(AppColors colors, {required bool marked}) {
    return SizedBox.fromSize(
      size: widget.previewSize,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadii.control),
          onTap: () => widget.actions.open(widget.page.id),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.control),
              border: marked
                  ? Border.all(color: colors.ink, width: AppSizes.currentBorder)
                  : null,
            ),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: PagePreview(
                previews: widget.previews,
                page: widget.page,
                side: PagePreviews.thumbnailSide,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// O que acompanha o dedo.
class _Feedback extends StatelessWidget {
  const _Feedback({required this.size, required this.label});

  final Size size;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.control),
        side: BorderSide(color: colors.ink, width: AppSizes.currentBorder),
      ),
      child: SizedBox.fromSize(
        size: size,
        child: Center(
          child: Text(label, style: AppText.item.copyWith(color: colors.ink)),
        ),
      ),
    );
  }
}
