/// As frases montadas a partir de filtros e falhas. São fixas: nada do que vem
/// da ponte, como mensagem, caminho ou nome, aparece na tela.
library;

import 'dart:math';

import '../../../../core/sharing/file_sharer.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/scan_export.dart';
import 'review_state.dart';

String filterName(AppLocalizations l10n, ScanFilter filter) => switch (filter) {
  ScanFilter.original => l10n.scannerFilterOriginal,
  ScanFilter.vivid => l10n.scannerFilterVivid,
  ScanFilter.lighten => l10n.scannerFilterLighten,
  ScanFilter.grayscale => l10n.scannerFilterGrayscale,
  ScanFilter.blackAndWhite => l10n.scannerFilterBlackAndWhite,
};

/// "Foto 2 não é JPEG, PNG nem HEIC." Sem o nome do arquivo.
String refusalMessage(
  AppLocalizations l10n,
  ScanRefusal refusal,
) => switch (refusal.problem) {
  ScanImageProblem.tooLarge => l10n.scannerPhotoTooLarge(refusal.number),
  ScanImageProblem.unsupportedFormat => l10n.scannerPhotoFormat(refusal.number),
  ScanImageProblem.unreadable => l10n.scannerPhotoUnreadable(refusal.number),
  null when refusal.failure is ScanOutOfMemory => l10n.scannerPhotoMemory(
    refusal.number,
  ),
  null => l10n.scannerPhotoUnreadable(refusal.number),
};

/// "Cores vivas em 2 · Tons de cinza em 1".
String filterSummary(AppLocalizations l10n, List<ScanPage> pages) => [
  for (final filter in ScanFilter.values)
    if (pages.where((page) => page.filter == filter).length case final count
        when count > 0)
      l10n.scannerFilterCount(filterName(l10n, filter), count),
].join(' · ');

/// Falha ao abrir a câmera, ler as fotos ou ajustar.
String addFailureMessage(AppLocalizations l10n, ScanFailure failure) =>
    switch (failure) {
      ScanOutOfSpace() => l10n.scannerPhotosOutOfSpace,
      ScanOutOfMemory() => l10n.scannerOutOfMemory,
      _ => l10n.scannerCameraFailed,
    };

String exportFailureMessage(
  AppLocalizations l10n,
  ScanFailure failure,
  ScanFormat format,
) => switch (failure) {
  ScanOutOfSpace() when format == ScanFormat.pdf => l10n.scannerPdfOutOfSpace,
  ScanOutOfSpace() => l10n.scannerJpegOutOfSpace,
  ScanOutOfMemory() => l10n.scannerOutOfMemory,
  ScanImageRejected(:final pageNumber?) => l10n.scannerPageRejected(pageNumber),
  _ => l10n.scannerExportFailed,
};

String shareFailureMessage(AppLocalizations l10n, FileShareFailure failure) =>
    switch (failure) {
      SharingUnavailable() => l10n.scannerShareFailed,
      SharingOutOfSpace() => l10n.scannerShareOutOfSpace,
    };

/// Em megabytes, como o iOS conta, e nunca "0,0".
double megabytes(int bytes) => max(0.1, bytes / 1000000);
