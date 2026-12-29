import 'dart:typed_data';

/// Pixels RGBA, sem alfa pré-multiplicado, linha por linha.
final class RasterImage {
  const RasterImage({
    required this.width,
    required this.height,
    required this.rgba,
  });

  final int width;
  final int height;
  final Uint8List rgba;
}
