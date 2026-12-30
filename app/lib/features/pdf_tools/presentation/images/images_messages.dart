import 'dart:math';

import '../../../../core/sharing/file_sharer.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/image_pdf_builder.dart';
import 'images_state.dart';

/// Em megabytes, como o iOS conta, e nunca "0,0".
double megabytes(int bytes) => max(0.1, bytes / 1000000);

/// Isola o nome, para letras que invertem a direção não embaralharem a frase.
/// As marcas de isolamento do próprio nome saem, para ele não escapar.
String isolated(String name) =>
    '\u2068${name.replaceAll(RegExp(r'[\u2066-\u2069]'), '')}\u2069';

/// O formato pela extensão, só para mostrar. O motor confere pelo conteúdo.
String? formatLabel(String name) =>
    switch (name.split('.').last.toLowerCase()) {
      'jpg' || 'jpeg' => 'JPEG',
      'heic' || 'heif' => 'HEIC',
      'png' => 'PNG',
      _ => null,
    };

/// Formato e tamanho de uma imagem da lista.
String imageDetails(AppLocalizations l10n, ImageItem item) {
  if (item.image == null) return l10n.pdfImagesReadingFile;
  return [
    ?formatLabel(item.name),
    if (item.sizeInBytes case final bytes?)
      l10n.pdfImagesSize(megabytes(bytes)),
  ].join(' · ');
}

String refusalMessage(AppLocalizations l10n, ImageRefusal refusal) {
  final name = isolated(refusal.name);
  return switch (refusal.failure) {
    PdfUnsupportedImage(:final reason) => switch (reason) {
      UnsupportedImageReason.tooLarge => l10n.pdfImagesRefusedTooLarge(name),
      UnsupportedImageReason.unsupportedFormat => l10n.pdfImagesRefusedFormat(
        name,
      ),
      UnsupportedImageReason.unreadable => l10n.pdfImagesRefusedUnreadable(
        name,
      ),
    },
    PdfOutOfMemory() => l10n.pdfImagesRefusedMemory(name),
    _ => l10n.pdfImagesRefusedOther(name),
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
  PdfOutOfSpace() when whileGenerating => l10n.pdfImagesOutOfSpace(
    // Arredondado para cima, de 10 em 10.
    ((sourceBytes + _spaceMargin) / 10000000).ceil() * 10,
  ),
  PdfOutOfSpace() => l10n.pdfImagesCopyOutOfSpace,
  PdfOutOfMemory() => l10n.pdfImagesOutOfMemory,
  PdfPermissionDenied() => l10n.pdfImagesPermissionDenied,
  // Uma imagem que já estava na lista e não abriu ao gerar.
  PdfUnsupportedImage(:final name, reason: UnsupportedImageReason.tooLarge) =>
    l10n.pdfImagesRefusedTooLarge(isolated(name)),
  PdfUnsupportedImage(:final name) => l10n.pdfImagesBrokenWhileGenerating(
    isolated(name),
  ),
  _ => l10n.pdfImagesFailed,
};

String shareFailureMessage(AppLocalizations l10n, FileShareFailure failure) =>
    switch (failure) {
      SharingUnavailable() => l10n.pdfImagesShareFailed,
      SharingOutOfSpace() => l10n.pdfImagesShareOutOfSpace,
    };
