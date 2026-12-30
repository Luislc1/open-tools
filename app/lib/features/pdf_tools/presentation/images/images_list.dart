import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/line_icon.dart';
import 'image_files.dart';
import 'image_thumbnails.dart';
import 'images_icons.dart';
import 'images_messages.dart';
import 'images_state.dart';

/// Uma imagem: alça, miniatura, nome, formato e tamanho, tirar.
class ImageRow extends StatelessWidget {
  const ImageRow({
    super.key,
    required this.item,
    required this.index,
    required this.count,
    required this.locked,
    required this.thumbnails,
    required this.onMove,
    required this.onRemove,
  });

  final ImageItem item;
  final int index;
  final int count;

  /// Gerando: a alça e o tirar somem.
  final bool locked;
  final ImageThumbnails thumbnails;

  /// Recebe a posição nova.
  final ValueChanged<int> onMove;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final large = AppTextScale.of(context) >= AppTextScale.singleColumn;
    final details = imageDetails(l10n, item);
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
              padding: const EdgeInsets.only(right: 12),
              child: ExcludeSemantics(
                child: _Thumbnail(item: item, thumbnails: thumbnails),
              ),
            ),
          Expanded(
            child: Semantics(
              container: true,
              label: [
                isolated(item.name),
                if (details.isNotEmpty) details,
                l10n.pdfImagesPosition(index + 1, count),
              ].join(', '),
              customSemanticsActions: locked
                  ? null
                  : {
                      if (index > 0)
                        CustomSemanticsAction(
                          label: l10n.pdfImagesMoveUp,
                        ): () =>
                            onMove(index - 1),
                      if (index < count - 1)
                        CustomSemanticsAction(
                          label: l10n.pdfImagesMoveDown,
                        ): () =>
                            onMove(index + 1),
                      CustomSemanticsAction(label: l10n.pdfImagesRemoveAction):
                          onRemove,
                    },
              child: ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: AppText.item.copyWith(color: colors.ink),
                    ),
                    if (details.isNotEmpty)
                      Text(
                        details,
                        style: AppText.support.copyWith(
                          color: colors.secondary,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          _hidden(
            locked,
            Semantics(
              button: true,
              label: l10n.pdfImagesRemove(isolated(item.name)),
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
}

/// Pede a miniatura enquanto a linha existe.
class _Thumbnail extends StatefulWidget {
  const _Thumbnail({required this.item, required this.thumbnails});

  final ImageItem item;
  final ImageThumbnails thumbnails;

  @override
  State<_Thumbnail> createState() => _ThumbnailState();
}

class _ThumbnailState extends State<_Thumbnail> {
  static const _side = 44.0;

  ValueListenable<ui.Image?>? _listenable;

  @override
  void initState() {
    super.initState();
    _show();
  }

  @override
  void didUpdateWidget(_Thumbnail old) {
    super.didUpdateWidget(old);
    // A leitura terminou.
    if (_listenable == null) _show();
  }

  void _show() {
    if (widget.item.image case final image?) {
      _listenable = widget.thumbnails.show(widget.item.id, image);
    }
  }

  @override
  void dispose() {
    if (_listenable != null) widget.thumbnails.hide(widget.item.id);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fallback = Center(
      child: LineIcon(imagesIcon, color: colors.secondary),
    );
    return Container(
      width: _side,
      height: _side,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.swatch),
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.swatch),
        border: Border.all(color: colors.control),
      ),
      child: switch (_listenable) {
        null => fallback,
        final listenable => ValueListenableBuilder(
          valueListenable: listenable,
          builder: (context, thumbnail, _) => thumbnail == null
              ? fallback
              : RotatedBox(
                  quarterTurns: thumbnailQuarterTurns(
                    widget.item.image!,
                    thumbnail,
                  ),
                  child: RawImage(image: thumbnail, fit: BoxFit.cover),
                ),
        ),
      },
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
          child: Text(l10n.pdfImagesMoveUp),
        ),
        MenuItemButton(
          style: style,
          onPressed: index < count - 1 ? () => onMove(index + 1) : null,
          child: Text(l10n.pdfImagesMoveDown),
        ),
      ],
      builder: (context, menu, _) => Semantics(
        button: true,
        label: l10n.pdfImagesHandle(isolated(name)),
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

/// As imagens que não entraram, e o motivo de cada uma.
class ImagesRefused extends StatelessWidget {
  const ImagesRefused({
    super.key,
    required this.refusals,
    required this.othersStayed,
    required this.onDismiss,
  });

  final List<ImageRefusal> refusals;
  final bool othersStayed;
  final VoidCallback onDismiss;

  static String title(
    AppLocalizations l10n,
    int count, {
    required bool othersStayed,
  }) => othersStayed
      ? l10n.pdfImagesRefusedTitleKept(count)
      : l10n.pdfImagesRefusedTitle(count);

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
              child: Text(l10n.pdfImagesDismiss),
            ),
          ),
        ],
      ),
    );
  }
}
