import 'dart:math';

import '../../../../core/sharing/file_sharer.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/pdf_writer.dart';
import 'merge_state.dart';

/// Em megabytes, como o iOS conta, e nunca "0,0".
double megabytes(int bytes) => max(0.1, bytes / 1000000);

/// Isola o nome, para letras que invertem a direção não embaralharem a frase.
/// As marcas de isolamento do próprio nome saem, para ele não escapar.
String isolated(String name) =>
    '\u2068${name.replaceAll(RegExp(r'[\u2066-\u2069]'), '')}\u2069';

String refusalMessage(AppLocalizations l10n, MergeRefusal refusal) {
  final name = isolated(refusal.name);
  return switch (refusal.failure) {
    PdfPasswordProtected() => l10n.pdfMergeRefusedPassword(name),
    PdfCorrupted() => l10n.pdfMergeRefusedCorrupted(name),
    PdfRestricted() => l10n.pdfMergeRefusedRestricted(name),
    PdfTooManyPages(:final maxPages) => l10n.pdfMergeRefusedPages(
      name,
      maxPages,
    ),
    PdfOutOfMemory() => l10n.pdfMergeRefusedMemory(name),
    _ => l10n.pdfMergeRefusedOther(name),
  };
}

/// Folga que a gravação exige além do tamanho das origens.
const _spaceMargin = 20 * 1000 * 1000;

String failureMessage(
  AppLocalizations l10n,
  PdfFailure failure, {
  required bool whileGenerating,
  required int sourceBytes,
}) => switch (failure) {
  PdfOutOfSpace() when whileGenerating => l10n.pdfMergeOutOfSpace(
    // Arredondado para cima, de 10 em 10.
    ((sourceBytes + _spaceMargin) / 10000000).ceil() * 10,
  ),
  PdfOutOfSpace() => l10n.pdfMergeCopyOutOfSpace,
  PdfOutOfMemory() => l10n.pdfMergeOutOfMemory,
  _ => l10n.pdfMergeFailed,
};

String shareFailureMessage(AppLocalizations l10n, FileShareFailure failure) =>
    switch (failure) {
      SharingUnavailable() => l10n.pdfMergeShareFailed,
      SharingOutOfSpace() => l10n.pdfMergeShareOutOfSpace,
    };
