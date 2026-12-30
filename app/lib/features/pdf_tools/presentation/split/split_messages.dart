import 'dart:math';

import '../../../../core/sharing/file_sharer.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/pdf_writer.dart';
import 'split_state.dart';

/// Em megabytes, como o iOS conta, e nunca "0,0".
double megabytes(int bytes) => max(0.1, bytes / 1000000);

/// Isola o nome, para letras que invertem a direção não embaralharem a frase.
/// As marcas de isolamento do próprio nome saem, para ele não escapar.
String isolated(String name) =>
    '\u2068${name.replaceAll(RegExp(r'[\u2066-\u2069]'), '')}\u2069';

String pagesLabel(AppLocalizations l10n, PageRange part) =>
    part.first == part.last
    ? l10n.pdfSplitPage('${part.first}')
    : l10n.pdfSplitPages('${part.first}', '${part.last}');

String previewTitle(AppLocalizations l10n, SplitMode mode, int count) =>
    mode == SplitMode.everyPage
    ? l10n.pdfSplitPreviewEveryPage(count)
    : l10n.pdfSplitPreview(count);

/// O que houve com o intervalo digitado em [ranges] e como corrigir.
String rangeMessage(
  AppLocalizations l10n,
  PageRangeFailure failure, {
  required String ranges,
}) {
  // Os números ficam como texto: podem não caber em um inteiro.
  List<String> numbers(String part) => [
    for (final match in RegExp('[0-9]+').allMatches(part)) match[0]!,
  ];
  switch (failure) {
    case PageRangeEmpty():
      return l10n.pdfSplitErrorEmpty;
    case PageRangeBadFormat(:final part):
      return RegExp(r'[^0-9\s\-\u2013\u2212]').hasMatch(part)
          ? l10n.pdfSplitErrorCharacters
          : l10n.pdfSplitErrorFormat(isolated(part));
    case PageRangeOutsideDocument(:final part, :final pageCount):
      final pages = numbers(part);
      if (pages.any((page) => int.tryParse(page) == 0)) {
        return l10n.pdfSplitErrorZero;
      }
      final missing = pages.firstWhere((page) {
        final number = int.tryParse(page);
        return number == null || number > pageCount;
      });
      return l10n.pdfSplitErrorOutside(missing, pageCount);
    case PageRangeInverted(:final part):
      final [first, last] = numbers(part);
      return l10n.pdfSplitErrorInverted(first, last);
    case PageRangeTooMany(:final maxRanges):
      final count = ranges
          .split(',')
          .where((part) => part.trim().isNotEmpty)
          .length;
      return l10n.pdfSplitErrorTooMany(count, maxRanges);
  }
}

String refusalMessage(AppLocalizations l10n, SplitRefusal refusal) {
  final name = isolated(refusal.name);
  return switch (refusal.failure) {
    PdfPasswordProtected() => l10n.pdfSplitRefusedPassword(name),
    PdfCorrupted() => l10n.pdfSplitRefusedCorrupted(name),
    PdfRestricted() => l10n.pdfSplitRefusedRestricted(name),
    PdfTooManyPages(:final maxPages) => l10n.pdfSplitRefusedPages(
      name,
      maxPages,
    ),
    PdfOutOfMemory() => l10n.pdfSplitRefusedMemory(name),
    _ => l10n.pdfSplitRefusedOther(name),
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
  PdfOutOfSpace() when whileGenerating => l10n.pdfSplitOutOfSpace(
    // Arredondado para cima, de 10 em 10.
    ((sourceBytes + _spaceMargin) / 10000000).ceil() * 10,
  ),
  PdfOutOfSpace() => l10n.pdfSplitCopyOutOfSpace,
  PdfOutOfMemory() => l10n.pdfSplitOutOfMemory,
  _ => l10n.pdfSplitFailed,
};

String shareFailureMessage(AppLocalizations l10n, FileShareFailure failure) =>
    switch (failure) {
      SharingUnavailable() => l10n.pdfSplitShareFailed,
      SharingOutOfSpace() => l10n.pdfSplitShareOutOfSpace,
    };
