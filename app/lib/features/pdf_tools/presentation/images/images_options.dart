import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/line_icon.dart';
import '../../../../shared/widgets/pressable.dart';
import '../../domain/image_pdf_builder.dart';

/// A escolha entre A4 e o tamanho da imagem, cada uma com o que faz.
class PageSizeOptions extends StatelessWidget {
  const PageSizeOptions({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final ImagePageSize selected;

  /// Sem valor, a escolha não muda.
  final ValueChanged<ImagePageSize>? onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final large = AppTextScale.of(context) >= AppTextScale.singleColumn;
    final options = [
      _option(
        context,
        ImagePageSize.a4,
        l10n.pdfImagesSizeA4,
        l10n.pdfImagesSizeA4Note,
      ),
      _option(
        context,
        ImagePageSize.image,
        l10n.pdfImagesSizeImage,
        l10n.pdfImagesSizeImageNote,
      ),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.screenMargin,
        18,
        AppSizes.screenMargin,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.pdfImagesPageSize,
              style: AppText.support.copyWith(color: colors.secondary),
            ),
          ),
          if (large)
            ...options
          else
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSizes.choiceGap,
                children: [
                  for (final option in options) Expanded(child: option),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _option(
    BuildContext context,
    ImagePageSize size,
    String label,
    String note,
  ) {
    final colors = context.colors;
    final chosen = size == selected;
    final radius = BorderRadius.circular(AppRadii.control);
    final choose = onSelected;
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: choose != null,
        selected: chosen,
        inMutuallyExclusiveGroup: true,
        child: Pressable(
          onTap: choose == null ? null : () => choose(size),
          child: Container(
            constraints: const BoxConstraints(
              minHeight: AppSizes.iconChoiceHeight,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            // Por cima, para o traço grosso não mudar o tamanho.
            foregroundDecoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: chosen ? colors.ink : colors.control,
                width: chosen ? AppSizes.currentBorder : AppSizes.controlBorder,
              ),
            ),
            child: Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: AppText.body.copyWith(
                          color: colors.ink,
                          fontWeight: chosen
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                      Text(
                        note,
                        style: AppText.support.copyWith(
                          color: colors.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
                // O lugar fica, para o texto não mudar de linha.
                Visibility.maintain(
                  visible: chosen,
                  child: LineIcon(LineIcons.check, color: colors.ink, size: 20),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
