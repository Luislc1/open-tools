import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app/features/qr_generator/data/export/png_writer.dart';
import 'package:app/features/qr_generator/domain/qr_style.dart';

/// Os pixels de um PNG, lidos pelo decodificador do Flutter.
class Pixels {
  Pixels._(this.width, this.height, this._rgba);

  static Future<Pixels> decode(Uint8List png) async {
    final codec = await ui.instantiateImageCodec(png);
    final image = (await codec.getNextFrame()).image;
    final data = await image.toByteData(
      format: ui.ImageByteFormat.rawStraightRgba,
    );
    final pixels = Pixels._(image.width, image.height, data!);
    image.dispose();
    codec.dispose();
    return pixels;
  }

  final int width;
  final int height;
  final ByteData _rgba;

  /// `0xRRGGBB`.
  int rgb(int x, int y) => _rgba.getUint32((y * width + x) * 4) >> 8;
}

/// Imagem de teste; [color] devolve `0xRRGGBBAA`.
LogoImage pngLogo(int width, int height, int Function(int x, int y) color) =>
    LogoImage(
      format: LogoFormat.png,
      bytes: writePng(
        width: width,
        height: height,
        alpha: true,
        row: (y) {
          final row = ByteData(width * 4);
          for (var x = 0; x < width; x++) {
            row.setUint32(x * 4, color(x, y));
          }
          return row.buffer.asUint8List();
        },
      ),
    );

/// Nomes dos blocos de um PNG, na ordem.
List<String> pngChunks(Uint8List png) {
  final chunks = <String>[];
  final data = ByteData.sublistView(png);
  for (var at = 8; at < png.length; at += 12 + data.getUint32(at)) {
    chunks.add(ascii.decode(png.sublist(at + 4, at + 8)));
  }
  return chunks;
}

/// JPEG de 16 x 8, metade vermelha à esquerda e metade azul à direita, sem
/// metadados.
const _plainJpeg =
    '/9j/wAARCAAIABADASIAAhEBAxEB/8QAHwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUFBAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkKFhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXGx8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEBAQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAECAxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRomJygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOEhYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9sAQwABAQEBAQECAQECAwICAgMEAwMDAwQFBAQEBAQFBgUFBQUFBQYGBgYGBgYGBwcHBwcHCAgICAgJCQkJCQkJCQkJ/9sAQwEBAQECAgIEAgIECQYFBgkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJ/90ABAAB/9oADAMBAAIRAxEAPwD8X6/Iev14r8h6/wBUP9GX/wCa2/7p/wD7vH+1H+kM/wDNIf8Ac9/7pn//2Q==';

/// O JPEG acima com um EXIF que pede rotação de 90 graus e carrega [secret].
Uint8List jpegWithExif(String secret) {
  final plain = base64Decode(_plainJpeg);
  final text = [...ascii.encode(secret), 0];
  final tiff = ByteData(38)
    ..setUint16(0, 0x4949) // little-endian
    ..setUint16(2, 42, Endian.little)
    ..setUint32(4, 8, Endian.little)
    ..setUint16(8, 2, Endian.little) // duas entradas
    ..setUint16(10, 0x010E, Endian.little) // ImageDescription
    ..setUint16(12, 2, Endian.little)
    ..setUint32(14, text.length, Endian.little)
    ..setUint32(18, 38, Endian.little)
    ..setUint16(22, 0x0112, Endian.little) // Orientation
    ..setUint16(24, 3, Endian.little)
    ..setUint32(26, 1, Endian.little)
    ..setUint16(30, 6, Endian.little);
  final exif = [
    ...ascii.encode('Exif'),
    0,
    0,
    ...tiff.buffer.asUint8List(),
    ...text,
  ];
  final length = exif.length + 2;
  return Uint8List.fromList([
    ...plain.take(2),
    0xFF,
    0xE1,
    length >> 8,
    length & 0xFF,
    ...exif,
    ...plain.skip(2),
  ]);
}
