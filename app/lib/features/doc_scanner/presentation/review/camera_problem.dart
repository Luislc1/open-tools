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
    required this.onAddPhotos,
    required this.onOpenSettings,
  });

  final ScanFailure failure;

  /// Páginas que continuam na revisão.
  final int pageCount;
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
    final steps = [
      openSettings == null
          ? l10n.scannerStepSettingsByHand
          : l10n.scannerStepOpenSettings,
      l10n.scannerStepEnableCamera,
      l10n.scannerStepComeBack,
    ];

    // Sem a tela de ajustes, as fotos são a ação principal.
    Widget? action;
    if (openSettings != null) {
      action = PrimaryButton(
        label: l10n.scannerOpenSettings,
        onPressed: openSettings,
      );
    } else if (add != null) {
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
                for (final (i, step) in steps.indexed)
                  Padding(
                    padding: scannerSide.copyWith(top: 6),
                    child: Text(
                      '${i + 1}. $step',
                      style: AppText.body.copyWith(color: colors.ink),
                    ),
                  ),
              if (openSettings != null && add != null) ...[
                Padding(
                  padding: scannerSide.copyWith(top: 14, bottom: 8),
                  child: Text(l10n.scannerMeanwhile, style: support),
                ),
                Padding(
                  padding: scannerSide,
                  child: Column(
                    spacing: AppSizes.choiceGap,
                    children: [
                      SecondaryButton(
                        label: l10n.scannerChooseGallery,
                        onPressed: () => add(ScanPhotoOrigin.gallery),
                      ),
                      SecondaryButton(
                        label: l10n.scannerChooseFiles,
                        onPressed: () => add(ScanPhotoOrigin.files),
                      ),
                    ],
                  ),
                ),
              ],
              if (pageCount > 0)
                Notice.neutral(l10n.scannerPagesKept(pageCount), info: true),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ],
    );
  }
}
