/// O que a tela lê das cópias de trabalho: a miniatura e o tamanho.
library;

import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

import '../../domain/image_pdf_builder.dart';

/// Devolve a imagem reduzida, com o maior lado em até [maxSide] pixels, ou nada
/// se não abrir. Quem recebe faz o `dispose`.
typedef ThumbnailLoader = Future<ui.Image?> Function(
  PdfImage image,
  int maxSide,
);

/// Em bytes, ou nada se não der para ler.
typedef FileSizeReader = Future<int?> Function(String path);

/// Acima disso, a linha fica com o ícone.
const maxThumbnailBytes = 40 * 1024 * 1024;

/// Para o que não é JPEG, que é o único decodificado já reduzido: o resto abre
/// no tamanho original, e cada milhão de pixels ocupa 4 MB.
const maxThumbnailPixels = 16 * 1000 * 1000;

const _jpegSignature = [0xFF, 0xD8, 0xFF];

/// Decodifica fora do `imageCache`, que assim não guarda as fotos.
Future<ui.Image?> loadImageThumbnail(PdfImage image, int maxSide) async {
  ui.ImmutableBuffer? buffer;
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  try {
    final file = File(image.file.path);
    if (await file.length() > maxThumbnailBytes) return null;
    if (image.pixelWidth * image.pixelHeight > maxThumbnailPixels &&
        !await _isJpeg(file)) {
      return null;
    }
    buffer = await ui.ImmutableBuffer.fromFilePath(file.path);
    descriptor = await ui.ImageDescriptor.encoded(buffer);
    final width = descriptor.width;
    final height = descriptor.height;
    codec = await descriptor.instantiateCodec(
      targetWidth: width >= height ? min(width, maxSide) : null,
      targetHeight: width >= height ? null : min(height, maxSide),
    );
    return (await codec.getNextFrame()).image;
  } on Exception {
    return null;
  } finally {
    codec?.dispose();
    descriptor?.dispose();
    buffer?.dispose();
  }
}

/// Pelos primeiros bytes: a extensão pode não dizer a verdade.
Future<bool> _isJpeg(File file) async {
  final head = await file
      .openRead(0, _jpegSignature.length)
      .expand((chunk) => chunk)
      .toList();
  return listEquals(head, _jpegSignature);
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
