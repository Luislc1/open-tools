import '../../../../core/photos/photo_picker.dart';
import '../../../../l10n/app_localizations.dart';
import 'import_result.dart';

String importRefusalMessage(AppLocalizations l10n, ImportRefusal refusal) {
  final number = refusal.photoNumber;
  return switch (refusal.failure) {
    ScanImageRejected(:final problem) => switch (problem) {
      ScanImageProblem.tooLarge => l10n.scannerImportRefusedTooLarge(number),
      ScanImageProblem.unsupportedFormat => l10n.scannerImportRefusedFormat(
        number,
      ),
      ScanImageProblem.unreadable => l10n.scannerImportRefusedUnreadable(
        number,
      ),
    },
    ScanOutOfMemory() => l10n.scannerImportRefusedMemory(number),
    _ => l10n.scannerImportRefusedOther(number),
  };
}

String importOverLimitMessage(AppLocalizations l10n, int remaining) =>
    l10n.scannerImportOverLimit(ScanSession.maxPages, remaining);

/// Só o tipo da falha escolhe a mensagem: nada do sistema chega à tela.
String importFailureMessage(AppLocalizations l10n, PickFailure failure) =>
    switch (failure) {
      PickOutOfSpace() => l10n.scannerImportOutOfSpace,
      PickCancelled() || PickFailed() => l10n.scannerImportFailed,
    };
