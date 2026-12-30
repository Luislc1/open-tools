import 'package:material_ui/material_ui.dart';

import '../../../../core/photos/photo_picker.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/motion.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/secondary_button.dart';

/// O escurecimento atrás do painel, como no protótipo.
const _barrierOpacity = 0.6;

/// Pergunta de onde vêm as fotos. Sem valor, a pessoa desistiu.
Future<PhotoSource?> showPhotoSourceSheet(BuildContext context) {
  final colors = context.colors;
  return showModalBottomSheet<PhotoSource>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: colors.background,
    barrierColor: Colors.black.withValues(alpha: _barrierOpacity),
    barrierLabel: AppLocalizations.of(context).scannerImportCancel,
    shape: RoundedRectangleBorder(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppRadii.plate),
      ),
      // No preto, o painel precisa de borda para se separar do fundo.
      side: Theme.of(context).brightness == Brightness.dark
          ? BorderSide(color: colors.control, width: AppSizes.controlBorder)
          : BorderSide.none,
    ),
    sheetAnimationStyle: reduceMotionOf(context)
        ? AnimationStyle.noAnimation
        : null,
    builder: (context) => const _PhotoSourceSheet(),
  );
}

class _PhotoSourceSheet extends StatelessWidget {
  const _PhotoSourceSheet();

  /// O segundo toque de um toque duplo não pode fechar a tela de baixo.
  void _choose(BuildContext context, [PhotoSource? source]) {
    if (ModalRoute.of(context)?.isCurrent ?? false) {
      Navigator.of(context).pop(source);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSizes.screenMargin,
        26,
        AppSizes.screenMargin,
        MediaQuery.paddingOf(context).bottom + 8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            namesRoute: true,
            child: Text(
              l10n.scannerImportSourceTitle,
              textScaler: MediaQuery.textScalerOf(context)
                  .clamp(maxScaleFactor: AppTextScale.large),
              style: AppText.headline.copyWith(color: context.colors.ink),
            ),
          ),
          const SizedBox(height: 8),
          Text(l10n.scannerImportSourceMessage),
          const SizedBox(height: 22),
          PrimaryButton(
            label: l10n.scannerImportGallery,
            onPressed: () => _choose(context, PhotoSource.gallery),
          ),
          const SizedBox(height: 10),
          SecondaryButton(
            label: l10n.scannerImportFiles,
            onPressed: () => _choose(context, PhotoSource.files),
          ),
          const SizedBox(height: 6),
          Center(
            child: TextButton(
              onPressed: () => _choose(context),
              child: Text(l10n.scannerImportCancel),
            ),
          ),
        ],
      ),
    );
  }
}
