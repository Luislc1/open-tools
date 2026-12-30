import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/line_icon.dart';
import '../../domain/pdf_writer.dart';
import 'merge_icons.dart';
import 'merge_messages.dart';
import 'merge_state.dart';

/// Um arquivo: alça, miniatura, nome, páginas e tamanho, tirar.
class MergeRow extends StatelessWidget {
  const MergeRow({
    super.key,
    required this.item,
    required this.index,
    required this.count,
    required this.locked,
    required this.onMove,
    required this.onRemove,
  });

  final MergeItem item;
  final int index;
  final int count;

  /// Gerando: a alça e o tirar somem.
  final bool locked;

  /// Recebe a posição nova.
  final ValueChanged<int> onMove;
  final VoidCallback onRemove;

  static const _thumbnail = Size(40, 52);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final large = AppTextScale.of(context) >= AppTextScale.singleColumn;
    final source = item.source;
    final details = source == null
        ? l10n.pdfMergeReadingFile
        : l10n.pdfMergeDetails(source.pageCount, megabytes(source.sizeInBytes));
    final tags = [
      if (source != null) ...[
        if (source.features.contains(PdfFeature.signature)) l10n.pdfMergeSigned,
        if (source.features.contains(PdfFeature.form)) l10n.pdfMergeForm,
      ],
    ];
    return Container(
      constraints: const BoxConstraints(minHeight: 68),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: colors.line, width: AppSizes.divider),
        ),
      ),
      child: Row(
        children: [
          _hidden(
            locked,
            ReorderableDragStartListener(
              index: index,
              enabled: !locked,
              child: _Handle(
                name: item.name,
                index: index,
                count: count,
                onMove: onMove,
              ),
            ),
          ),
          // Com fonte grande, a largura é do nome.
          if (!large)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: ExcludeSemantics(child: _preview(colors)),
            ),
          Expanded(
            child: Semantics(
              container: true,
              label: [
                isolated(item.name),
                details,
                ...tags,
                l10n.pdfMergePosition(index + 1, count),
              ].join(', '),
              customSemanticsActions: locked
                  ? null
                  : {
                      if (index > 0)
                        CustomSemanticsAction(label: l10n.pdfMergeMoveUp): () =>
                            onMove(index - 1),
                      if (index < count - 1)
                        CustomSemanticsAction(
                          label: l10n.pdfMergeMoveDown,
                        ): () =>
                            onMove(index + 1),
                    },
              child: ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: AppText.item.copyWith(color: colors.ink),
                    ),
                    Text(
                      details,
                      style: AppText.support.copyWith(color: colors.secondary),
                    ),
                    for (final tag in tags) _Tag(tag),
                  ],
                ),
              ),
            ),
          ),
          _hidden(
            locked,
            Semantics(
              button: true,
              label: l10n.pdfMergeRemove(isolated(item.name)),
              child: InkWell(
                onTap: onRemove,
                child: SizedBox.square(
                  dimension: AppSizes.minTouch,
                  child: Center(child: LineIcon(removeIcon, color: colors.ink)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// O lugar continua ocupado, para a linha não mudar.
  Widget _hidden(bool hidden, Widget child) => Visibility(
    visible: !hidden,
    maintainSize: true,
    maintainAnimation: true,
    maintainState: true,
    child: child,
  );

  Widget _preview(AppColors colors) {
    final fallback = Center(
      child: LineIcon(LineIcons.pdf, color: colors.onShortcut),
    );
    final bytes = item.thumbnail;
    return Container(
      width: _thumbnail.width,
      height: _thumbnail.height,
      // A página continua branca no tema preto, porque é o documento.
      color: colors.shortcut,
      foregroundDecoration: BoxDecoration(
        border: Border.all(color: colors.control),
      ),
      child: bytes == null
          ? fallback
          : Image.memory(
              bytes,
              fit: BoxFit.contain,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => fallback,
            ),
    );
  }
}

/// Arrastar muda a ordem; tocar oferece os mesmos movimentos.
class _Handle extends StatelessWidget {
  const _Handle({
    required this.name,
    required this.index,
    required this.count,
    required this.onMove,
  });

  final String name;
  final int index;
  final int count;
  final ValueChanged<int> onMove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final style = MenuItemButton.styleFrom(
      textStyle: AppText.body,
      minimumSize: const Size.square(AppSizes.minTouch),
    );
    return MenuAnchor(
      menuChildren: [
        MenuItemButton(
          style: style,
          onPressed: index > 0 ? () => onMove(index - 1) : null,
          child: Text(l10n.pdfMergeMoveUp),
        ),
        MenuItemButton(
          style: style,
          onPressed: index < count - 1 ? () => onMove(index + 1) : null,
          child: Text(l10n.pdfMergeMoveDown),
        ),
      ],
      builder: (context, menu, _) => Semantics(
        button: true,
        label: l10n.pdfMergeHandle(isolated(name)),
        child: InkWell(
          onTap: () => menu.isOpen ? menu.close() : menu.open(),
          child: SizedBox.square(
            dimension: AppSizes.minTouch,
            child: Center(child: LineIcon(dragIcon, color: colors.secondary)),
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.swatch),
        border: Border.all(color: colors.control),
      ),
      child: Text(label, style: AppText.support.copyWith(color: colors.ink)),
    );
  }
}

/// Os arquivos que não entraram, e o motivo de cada um.
class MergeRefused extends StatelessWidget {
  const MergeRefused({
    super.key,
    required this.refusals,
    required this.othersStayed,
    required this.onDismiss,
  });

  final List<MergeRefusal> refusals;
  final bool othersStayed;
  final VoidCallback onDismiss;

  static String title(
    AppLocalizations l10n,
    int count, {
    required bool othersStayed,
  }) => othersStayed
      ? l10n.pdfMergeRefusedTitleKept(count)
      : l10n.pdfMergeRefusedTitle(count);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final style = AppText.support.copyWith(color: colors.ink);
    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSizes.screenMargin,
        12,
        AppSizes.screenMargin,
        4,
      ),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: colors.error, width: AppSizes.errorBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              LineIcon(
                LineIcons.alert,
                color: colors.error,
                size: 20,
                fill: colors.background,
              ),
              Expanded(
                child: Text(
                  title(l10n, refusals.length, othersStayed: othersStayed),
                  style: style.copyWith(
                    color: colors.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          for (final refusal in refusals)
            Text(refusalMessage(l10n, refusal), style: style),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: onDismiss,
              style: TextButton.styleFrom(
                foregroundColor: colors.ink,
                minimumSize: const Size.square(AppSizes.minTouch),
                padding: EdgeInsets.zero,
                textStyle: AppText.bodyStrong.copyWith(
                  decoration: TextDecoration.underline,
                ),
              ),
              child: Text(l10n.pdfMergeDismiss),
            ),
          ),
        ],
      ),
    );
  }
}

/// A faixa "Antes de unir": só o que os arquivos da lista podem perder.
class MergeLosses extends StatelessWidget {
  const MergeLosses({super.key, required this.items, required this.losses});

  final List<MergeItem> items;
  final Set<PdfFeature> losses;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    bool has(MergeItem item, PdfFeature feature) =>
        losses.contains(feature) &&
        (item.source?.features.contains(feature) ?? false);
    final lines = [
      for (final item in items) ...[
        if (has(item, PdfFeature.signature))
          l10n.pdfMergeLossSignature(isolated(item.name)),
        if (has(item, PdfFeature.form))
          l10n.pdfMergeLossForm(isolated(item.name)),
      ],
      // Os marcadores do primeiro ficam.
      for (final item in items.skip(1))
        if (has(item, PdfFeature.bookmarks))
          l10n.pdfMergeLossBookmarks(isolated(item.name)),
    ];
    final style = AppText.support.copyWith(color: colors.ink);
    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSizes.screenMargin,
        14,
        AppSizes.screenMargin,
        0,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: colors.soft,
        borderRadius: BorderRadius.circular(AppRadii.control),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.pdfMergeBefore,
              style: AppText.bodyStrong.copyWith(color: colors.ink),
            ),
          ),
          for (final line in lines) Text(line, style: style),
        ],
      ),
    );
  }
}
