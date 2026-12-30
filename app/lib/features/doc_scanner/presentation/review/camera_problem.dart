import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/action_area.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/secondary_button.dart';
import '../../domain/scan_failure.dart';
import 'review_screen.dart';
import 'scanner_icons.dart';
import 'scanner_widgets.dart';

/// Câmera indisponível ou permissão negada, com o caminho que sobra.
class CameraProblemScreen extends StatelessWidget {
  const CameraProblemScreen({
    super.key,
    required this.failure,
    required this.pageCount,
    required this.adding,
    required this.onAddPhotos,
    required this.onOpenSettings,
  });

  final ScanFailure failure;

  /// Páginas que continuam na revisão.
  final int pageCount;

  /// Há fotos chegando: os botões ficam desligados.
  final bool adding;
  final ValueChanged<ScanPhotoOrigin>? onAddPhotos;
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final denied = failure is ScanPermissionDenied;
    final add = onAddPhotos;
    final openSettings = denied ? onOpenSettings : null;
    final support = AppText.support.copyWith(color: colors.secondary);
    // Cada passo e o nome do botão ou da chave, em negrito.
    final steps = [
      openSettings == null
          ? (l10n.scannerStepSettingsByHand, null)
          : (l10n.scannerStepOpenSettings, l10n.scannerOpenSettings),
      (l10n.scannerStepEnableCamera, l10n.scannerCameraSwitch),
      (l10n.scannerStepComeBack, null),
    ];

    Widget photos(String label, ScanPhotoOrigin origin) => IconOutlineButton(
      label: label,
      onPressed: adding ? null : () => add!(origin),
    );

    // Sem permissão, a ação principal são os Ajustes; sem câmera, as fotos.
    Widget? action;
    if (adding) {
      action = PrimaryButton(
        label: l10n.scannerSavingPages,
        onPressed: null,
        busy: true,
      );
    } else if (openSettings != null) {
      action = PrimaryButton(
        label: l10n.scannerOpenSettings,
        onPressed: openSettings,
      );
    } else if (!denied && add != null) {
      action = Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [
          PrimaryButton(
            label: l10n.scannerChooseGallery,
            onPressed: () => add(ScanPhotoOrigin.gallery),
          ),
          SecondaryButton(
            label: l10n.scannerChooseFiles,
            onPressed: () => add(ScanPhotoOrigin.files),
          ),
        ],
      );
    }
    // Ocupado, as escolhas continuam à vista, desligadas.
    final unavailableChoices = adding && !denied && add != null;

    return ScannerBody(
      title: l10n.scannerTitle,
      action: action == null ? null : ActionArea(child: action),
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ScannerEmpty(
                icon: cameraOffIcon,
                title: denied
                    ? l10n.scannerDeniedTitle
                    : l10n.scannerUnavailableTitle,
                message: denied
                    ? l10n.scannerDeniedMessage
                    : add == null
                    ? l10n.scannerUnavailableMessage
                    : '${l10n.scannerUnavailableMessage} '
                          '${l10n.scannerUsePhotos}',
              ),
              if (denied)
                for (final (i, (step, bold)) in steps.indexed)
                  _Step(number: i + 1, text: step, bold: bold),
              if (unavailableChoices)
                Padding(
                  padding: scannerSide,
                  child: Column(
                    spacing: AppSizes.choiceGap,
                    children: [
                      photos(
                        l10n.scannerChooseGallery,
                        ScanPhotoOrigin.gallery,
                      ),
                      photos(l10n.scannerChooseFiles, ScanPhotoOrigin.files),
                    ],
                  ),
                ),
              if (denied && add != null) ...[
                Padding(
                  padding: scannerSide.copyWith(top: 14, bottom: 8),
                  child: Text(l10n.scannerMeanwhile, style: support),
                ),
                Padding(
                  padding: scannerSide,
                  child: ScannerPair(
                    first: photos(
                      l10n.scannerFromGallery,
                      ScanPhotoOrigin.gallery,
                    ),
                    second: photos(
                      l10n.scannerFromFiles,
                      ScanPhotoOrigin.files,
                    ),
                  ),
                ),
              ],
              if (pageCount > 0)
                // Sem permissão, o caminho passa pelos Ajustes, e o iOS pode
                // reiniciar o app: as páginas não estão garantidas.
                Notice.neutral(
                  denied
                      ? l10n.scannerPagesAtRisk(pageCount)
                      : l10n.scannerPagesKept(pageCount),
                  info: true,
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ],
    );
  }
}

/// Um passo, com o número num círculo.
class _Step extends StatelessWidget {
  const _Step({required this.number, required this.text, this.bold});

  final int number;
  final String text;

  /// O trecho de [text] em destaque.
  final String? bold;

  static const _circle = 26.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = AppText.body.copyWith(color: colors.ink);
    final scaler = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: AppTextScale.large);
    final size = scaler.scale(_circle);
    final strong = bold;
    final at = strong == null ? -1 : text.indexOf(strong);
    return Padding(
      padding: scannerSide.copyWith(top: 8),
      child: MergeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: colors.ink,
                  width: AppSizes.outlineBorder,
                ),
              ),
              child: Text(
                '$number',
                textScaler: scaler,
                style: AppText.shortcut.copyWith(color: colors.ink),
              ),
            ),
            Expanded(
              child: at < 0
                  ? Text(text, style: style)
                  : Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: text.substring(0, at)),
                          TextSpan(
                            text: strong,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          TextSpan(text: text.substring(at + strong!.length)),
                        ],
                      ),
                      style: style,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
