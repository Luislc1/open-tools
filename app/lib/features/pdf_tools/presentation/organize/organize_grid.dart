import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/line_icon.dart';
import '../../domain/pdf_writer.dart';
import 'organize_icons.dart';
import 'page_thumbnails.dart';

/// O que se faz com uma página da grade.
abstract interface class OrganizePageActions {
  void toggle(int number);
  void move(int number, int to);
  void rotate(int number, int quarterTurns);
  void delete(int number);
  void dragStarted(BuildContext page);
  void dragUpdated(Offset position);
  void dragEnded();
}

const _spacing = 12.0;
const _rowSpacing = 14.0;

/// As miniaturas, montadas só quando aparecem.
class OrganizeGrid extends StatelessWidget {
  const OrganizeGrid({
    super.key,
    required this.pages,
    required this.isSelected,
    required this.locked,
    required this.thumbnails,
    required this.actions,
  });

  final List<PlannedPage> pages;
  final bool Function(int number) isSelected;

  /// Gerando ou lendo outro arquivo: nada muda.
  final bool locked;
  final PageThumbnails thumbnails;
  final OrganizePageActions actions;

  @override
  Widget build(BuildContext context) {
    final large = AppTextScale.of(context) >= AppTextScale.singleColumn;
    // Sempre duas linhas: com muitos algarismos, "girada" desce.
    final label =
        MediaQuery.textScalerOf(context).scale(AppText.support.fontSize!) *
        AppText.support.height! *
        2;
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.screenMargin,
        6,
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
              mainAxisExtent: preview + 4 + label.ceilToDouble() + 2,
            ),
            itemCount: pages.length,
            // A célula acompanha a página, e com ela o foco do VoiceOver.
            findChildIndexCallback: (key) {
              final number = (key as ValueKey<int>).value;
              final index = pages.indexWhere((page) => page.number == number);
              return index < 0 ? null : index;
            },
            itemBuilder: (context, index) => _PageCell(
              key: ValueKey(pages[index].number),
              page: pages[index],
              index: index,
              count: pages.length,
              selected: isSelected(pages[index].number),
              locked: locked,
              previewSize: Size(width, preview),
              thumbnails: thumbnails,
              actions: actions,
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
    required this.selected,
    required this.locked,
    required this.previewSize,
    required this.thumbnails,
    required this.actions,
  });

  final PlannedPage page;
  final int index;
  final int count;
  final bool selected;
  final bool locked;
  final Size previewSize;
  final PageThumbnails thumbnails;
  final OrganizePageActions actions;

  @override
  State<_PageCell> createState() => _PageCellState();
}

class _PageCellState extends State<_PageCell>
    with AutomaticKeepAliveClientMixin {
  late ValueListenable<Uint8List?> _image;
  bool _dragging = false;

  /// Arrastando, a célula não é desmontada ao sair da tela.
  @override
  bool get wantKeepAlive => _dragging;

  @override
  void initState() {
    super.initState();
    _image = widget.thumbnails.show(widget.page.number);
  }

  @override
  void didUpdateWidget(_PageCell old) {
    super.didUpdateWidget(old);
    // A chave fixa a página, mas o arquivo pode ser outro.
    if (!identical(old.thumbnails, widget.thumbnails)) {
      old.thumbnails.hide(old.page.number);
      _image = widget.thumbnails.show(widget.page.number);
    }
  }

  @override
  void dispose() {
    widget.thumbnails.hide(widget.page.number);
    super.dispose();
  }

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
    final PlannedPage(:number, :degrees) = widget.page;
    final index = widget.index;
    final actions = widget.actions;
    final locked = widget.locked;
    return Semantics(
      container: true,
      button: true,
      enabled: !locked,
      selected: widget.selected,
      label: [
        l10n.pdfOrganizePage(number),
        if (degrees != 0) l10n.pdfOrganizeRotatedDegrees(degrees),
        l10n.pdfOrganizePosition(index + 1, widget.count),
      ].join(', '),
      onTap: locked ? null : () => actions.toggle(number),
      customSemanticsActions: locked
          ? null
          : {
              if (index > 0)
                CustomSemanticsAction(label: l10n.pdfOrganizeMoveEarlier): () =>
                    actions.move(number, index - 1),
              if (index < widget.count - 1)
                CustomSemanticsAction(label: l10n.pdfOrganizeMoveLater): () =>
                    actions.move(number, index + 1),
              CustomSemanticsAction(label: l10n.pdfOrganizeRotateRight): () =>
                  actions.rotate(number, 1),
              CustomSemanticsAction(label: l10n.pdfOrganizeRotateLeft): () =>
                  actions.rotate(number, -1),
              if (widget.count > 1)
                CustomSemanticsAction(label: l10n.pdfOrganizeDelete): () =>
                    actions.delete(number),
            },
      child: ExcludeSemantics(
        child: DragTarget<int>(
          onWillAcceptWithDetails: (details) =>
              !locked && details.data != number,
          onAcceptWithDetails: (details) => actions.move(details.data, index),
          builder: (context, candidates, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: [
              LongPressDraggable<int>(
                data: number,
                delay: const Duration(milliseconds: 400),
                maxSimultaneousDrags: locked ? 0 : 1,
                onDragStarted: () {
                  _setDragging(true);
                  actions.dragStarted(context);
                },
                onDragUpdate: (details) =>
                    actions.dragUpdated(details.globalPosition),
                // Chamados mesmo com a célula já desmontada.
                onDragCompleted: _dragEnded,
                onDraggableCanceled: (_, _) => _dragEnded(),
                feedback: _Feedback(size: widget.previewSize, label: '$number'),
                child: _preview(colors, target: candidates.isNotEmpty),
              ),
              Text(
                degrees == 0 ? '$number' : l10n.pdfOrganizePageRotated(number),
                textAlign: TextAlign.center,
                maxLines: 2,
                style: AppText.support.copyWith(color: colors.secondary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _preview(AppColors colors, {required bool target}) {
    final marked = widget.selected || target || _dragging;
    final number = widget.page.number;
    return SizedBox.fromSize(
      size: widget.previewSize,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadii.control),
          onTap: widget.locked ? null : () => widget.actions.toggle(number),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.control),
              border: marked
                  ? Border.all(color: colors.ink, width: AppSizes.currentBorder)
                  : null,
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: RotatedBox(
                    quarterTurns: widget.page.quarterTurns,
                    child: ValueListenableBuilder(
                      valueListenable: _image,
                      builder: (context, bytes, _) => _sheet(colors, bytes),
                    ),
                  ),
                ),
                if (widget.selected)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.ink,
                        shape: BoxShape.circle,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: LineIcon(
                          LineIcons.check,
                          color: colors.background,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// A página continua branca no tema preto, porque é o documento.
  Widget _sheet(AppColors colors, Uint8List? bytes) {
    final border = Border.all(color: colors.control);
    final placeholder = AspectRatio(
      aspectRatio: 1 / 1.414,
      child: DecoratedBox(
        decoration: BoxDecoration(color: colors.shortcut, border: border),
        child: Center(child: LineIcon(LineIcons.pdf, color: colors.onShortcut)),
      ),
    );
    return Center(
      child: bytes == null
          ? placeholder
          : DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(border: border),
              child: Image.memory(
                bytes,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => placeholder,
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

/// Quantas páginas há ou estão escolhidas, Limpar e Desfazer.
class OrganizeStatusLine extends StatelessWidget {
  const OrganizeStatusLine({
    super.key,
    required this.status,
    this.onClear,
    this.onUndo,
  });

  final String status;

  /// Sem valor, some.
  final VoidCallback? onClear;

  /// Sem valor, fica desligado.
  final VoidCallback? onUndo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final style = TextButton.styleFrom(
      foregroundColor: colors.ink,
      disabledForegroundColor: colors.secondary,
      minimumSize: const Size.square(AppSizes.minTouch),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      textStyle: AppText.bodyStrong.copyWith(
        decoration: TextDecoration.underline,
      ),
    );
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      children: [
        Text(status, style: AppText.bodyStrong.copyWith(color: colors.ink)),
        Wrap(
          spacing: 4,
          children: [
            if (onClear != null)
              TextButton(
                onPressed: onClear,
                style: style,
                child: Text(l10n.pdfOrganizeClear),
              ),
            TextButton.icon(
              onPressed: onUndo,
              style: style,
              icon: LineIcon(
                undoIcon,
                color: onUndo == null ? colors.secondary : colors.ink,
                size: 20,
              ),
              label: Text(l10n.pdfOrganizeUndo),
            ),
          ],
        ),
      ],
    );
  }
}
