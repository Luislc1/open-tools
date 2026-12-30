/// O que a tela lê das cópias de trabalho e das miniaturas.
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

/// Abre os bytes de uma miniatura, ou devolve nada se não der. Quem recebe faz
/// o `dispose`.
typedef ThumbnailDecoder = Future<ui.Image?> Function(Uint8List bytes);

/// Em bytes, ou nada se não der para ler.
typedef FileSizeReader = Future<int?> Function(String path);

/// Decodifica fora do `imageCache`, que assim não guarda as fotos.
Future<ui.Image?> decodeThumbnail(Uint8List bytes) async {
  ui.Codec? codec;
  try {
    codec = await ui.instantiateImageCodec(bytes);
    return (await codec.getNextFrame()).image;
  } on Exception {
    return null;
  } finally {
    codec?.dispose();
  }
}

Future<int?> readFileSize(String path) async {
  try {
    return await File(path).length();
  } on FileSystemException {
    return null;
  }
}
