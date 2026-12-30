/// O que a tela lê das cópias de trabalho: a miniatura e o tamanho.
library;

import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import '../../domain/image_pdf_builder.dart';

/// Devolve a imagem reduzida, com o maior lado em até [maxSide] pixels, ou nada
/// se não abrir. Quem recebe faz o `dispose`.
typedef ThumbnailLoader = Future<ui.Image?> Function(
  PdfImage image,
  int maxSide,
);

/// Em bytes, ou nada se não der para ler.
typedef FileSizeReader = Future<int?> Function(String path);

/// Decodifica fora do `imageCache`, que assim não guarda as fotos.
Future<ui.Image?> loadImageThumbnail(PdfImage image, int maxSide) async {
  try {
    final buffer = await ui.ImmutableBuffer.fromFilePath(image.file.path);
    final codec = await ui.instantiateImageCodecWithSize(
      buffer,
      getTargetSize: (width, height) => width >= height
          ? ui.TargetImageSize(width: min(width, maxSide))
          : ui.TargetImageSize(height: min(height, maxSide)),
    );
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  } on Exception {
    return null;
  }
}

Future<int?> readFileSize(String path) async {
  try {
    return await File(path).length();
  } on FileSystemException {
    return null;
  }
}

/// Quantos quartos de volta faltam na miniatura [decoded] de uma foto deitada
/// pela marca EXIF. Nem todo decodificador aplica a marca: se os lados já vêm
/// como a foto é vista, não há o que girar.
int thumbnailQuarterTurns(PdfImage image, ui.Image decoded) {
  if (image.exifOrientation < 5 || image.width == image.height) return 0;
  if ((decoded.width > decoded.height) == (image.width > image.height)) {
    return 0;
  }
  return image.exifOrientation <= 6 ? 1 : 3;
}
