import '../../../../l10n/app_localizations.dart';
import '../../domain/page_processor.dart';

String cornerName(AppLocalizations l10n, ScanCorner corner) => switch (corner) {
  ScanCorner.topLeft => l10n.scannerCropCornerTopLeft,
  ScanCorner.topRight => l10n.scannerCropCornerTopRight,
  ScanCorner.bottomRight => l10n.scannerCropCornerBottomRight,
  ScanCorner.bottomLeft => l10n.scannerCropCornerBottomLeft,
};

String cornerPosition(AppLocalizations l10n, ScanPoint point) =>
    l10n.scannerCropPosition((point.x * 100).round(), (point.y * 100).round());

String cornerProblemMessage(AppLocalizations l10n, CornerProblem problem) =>
    switch (problem) {
      CornerProblem.outsideImage => l10n.scannerCropOutside,
      CornerProblem.notConvex => l10n.scannerCropNotConvex,
      CornerProblem.tooSmall => l10n.scannerCropTooSmall,
    };

/// Só o tipo da falha escolhe a mensagem: nada do sistema chega à tela.
String cropFailureMessage(AppLocalizations l10n, ScanFailure failure) =>
    switch (failure) {
      ScanOutOfMemory() => l10n.scannerCropOutOfMemory,
      ScanImageRejected() => l10n.scannerCropUnreadable,
      _ => l10n.scannerCropFailed,
    };
