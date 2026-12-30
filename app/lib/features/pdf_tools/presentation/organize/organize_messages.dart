import 'dart:math';

import '../../../../core/sharing/file_sharer.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/pdf_writer.dart';
import 'organize_state.dart';

/// Em megabytes, como o iOS conta, e nunca "0,0".
double megabytes(int bytes) => max(0.1, bytes / 1000000);

/// Isola o nome, para letras que invertem a direção não embaralharem a frase.
/// As marcas de isolamento do próprio nome saem, para ele não escapar.
String isolated(String name) =>
    '\u2068${name.replaceAll(RegExp(r'[\u2066-\u2069]'), '')}\u2069';

/// O que se perde, uma frase por item que o arquivo tem.
List<String> lossLines(
  AppLocalizations l10n,
  Set<PdfFeature> losses, {
  required String name,
}) => [
  if (losses.contains(PdfFeature.signature))
    l10n.pdfOrganizeLossSignature(isolated(name)),
  if (losses.contains(PdfFeature.form))
    l10n.pdfOrganizeLossForm(isolated(name)),
  if (losses.contains(PdfFeature.links)) l10n.pdfOrganizeLossLinks,
  if (losses.contains(PdfFeature.bookmarks)) l10n.pdfOrganizeLossBookmarks,
];

String refusalMessage(AppLocalizations l10n, OrganizeRefusal refusal) {
  final name = isolated(refusal.name);
  return switch (refusal.failure) {
    PdfPasswordProtected() => l10n.pdfOrganizeRefusedPassword(name),
    PdfCorrupted() => l10n.pdfOrganizeRefusedCorrupted(name),
    PdfRestricted() => l10n.pdfOrganizeRefusedRestricted(name),
    PdfTooManyPages(:final maxPages) => l10n.pdfOrganizeRefusedPages(
      name,
      maxPages,
    ),
    PdfOutOfMemory() => l10n.pdfOrganizeRefusedMemory(name),
    _ => l10n.pdfOrganizeRefusedOther(name),
  };
}

/// Folga que a gravação exige além do tamanho da origem.
const _spaceMargin = 20 * 1000 * 1000;

String failureMessage(
  AppLocalizations l10n,
  PdfFailure failure, {
  required bool whileGenerating,
  required int sourceBytes,
}) => switch (failure) {
  PdfOutOfSpace() when whileGenerating => l10n.pdfOrganizeOutOfSpace(
    // Arredondado para cima, de 10 em 10.
    ((sourceBytes + _spaceMargin) / 10000000).ceil() * 10,
  ),
  PdfOutOfSpace() => l10n.pdfOrganizeCopyOutOfSpace,
  PdfOutOfMemory() => l10n.pdfOrganizeOutOfMemory,
  _ => l10n.pdfOrganizeFailed,
};

String shareFailureMessage(AppLocalizations l10n, FileShareFailure failure) =>
    switch (failure) {
      SharingUnavailable() => l10n.pdfOrganizeShareFailed,
      SharingOutOfSpace() => l10n.pdfOrganizeShareOutOfSpace,
    };
