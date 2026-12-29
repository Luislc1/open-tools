import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../../domain/qr_style.dart';
import 'raster_image.dart';

/// Limites conferidos antes de decodificar o logo.
const maxLogoBytes = 20 * 1024 * 1024;
const maxLogoSide = 12000;

/// Cabem as fotos de 48 MP, porque o JPEG é decodificado já reduzido.
const maxJpegPixels = 50 * 1000 * 1000;

/// Menor que o do JPEG: o PNG é aberto no tamanho original, mesmo quando se
/// pede menor, e cada milhão de pixels ocupa 4 MB.
const maxPngPixels = 16 * 1000 * 1000;

/// Decodifica o logo para caber em um quadrado de [box] pixels, na proporção
/// original. Sem [enlarge], uma imagem menor fica do tamanho que tem.
///
/// Só os pixels saem daqui: EXIF, GPS e os demais metadados ficam para trás.
/// Devolve `null` se a imagem não for PNG ou JPEG, for um PNG animado, passar
/// dos limites ou não abrir.
///
/// Usa `dart:ui`, que só funciona no isolate principal; a decodificação em si
/// roda nas threads do motor do Flutter, sem travar a interface.
Future<RasterImage?> decodeLogo(
  LogoImage logo, {
  required int box,
  required bool enlarge,
}) async {
  final bytes = logo.bytes;
  final isPng = _startsWith(bytes, _pngSignature);
  if (bytes.length > maxLogoBytes ||
      !(isPng || _startsWith(bytes, _jpegSignature)) ||
      (isPng && _isAnimated(bytes))) {
    return null;
  }

  ui.ImmutableBuffer? buffer;
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  ui.Image? decoded;
  ui.Image? resized;
  try {
    buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    // Lê só o cabeçalho.
    descriptor = await ui.ImageDescriptor.encoded(buffer);
    final width = descriptor.width;
    final height = descriptor.height;
    if (width <= 0 ||
        height <= 0 ||
        width > maxLogoSide ||
        height > maxLogoSide ||
        width * height > (isPng ? maxPngPixels : maxJpegPixels)) {
      return null;
    }

    var scale = box / math.max(width, height);
    if (!enlarge) scale = math.min(scale, 1);
    final targetWidth = math.max(1, (width * scale).round());
    final targetHeight = math.max(1, (height * scale).round());

    // Decodifica com até o dobro do tamanho final e reduz com mipmaps, para
    // uma foto grande não virar um logo serrilhado.
    codec = await descriptor.instantiateCodec(
      targetWidth: math.min(width, targetWidth * 2),
      targetHeight: math.min(height, targetHeight * 2),
    );
    decoded = (await codec.getNextFrame()).image;
    resized = await _resize(decoded, targetWidth, targetHeight);
    final data = await resized.toByteData(
      format: ui.ImageByteFormat.rawStraightRgba,
    );
    if (data == null) return null;
    return RasterImage(
      width: targetWidth,
      height: targetHeight,
      rgba: data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
  } on Exception {
    // É assim que `dart:ui` recusa dados que não são uma imagem.
    return null;
  } finally {
    resized?.dispose();
    decoded?.dispose();
    codec?.dispose();
    descriptor?.dispose();
    buffer?.dispose();
  }
}

Future<ui.Image> _resize(ui.Image image, int width, int height) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawImageRect(
    image,
    ui.Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
    ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    ui.Paint()..filterQuality = ui.FilterQuality.medium,
  );
  final picture = recorder.endRecording();
  try {
    return await picture.toImage(width, height);
  } finally {
    picture.dispose();
  }
}

const _pngSignature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
const _jpegSignature = [0xFF, 0xD8, 0xFF];

bool _startsWith(Uint8List bytes, List<int> signature) =>
    bytes.length > signature.length &&
    Iterable<int>.generate(signature.length)
        .every((i) => bytes[i] == signature[i]);

/// APNG: tem o bloco `acTL` antes dos dados da imagem.
bool _isAnimated(Uint8List png) {
  final data = ByteData.sublistView(png);
  // Cada bloco é tamanho (4 bytes), nome (4), dados e CRC (4).
  for (var at = 8; at + 8 <= png.length; at += 12 + data.getUint32(at)) {
    final name = String.fromCharCodes(png, at + 4, at + 8);
    if (name == 'acTL') return true;
    if (name == 'IDAT') break;
  }
  return false;
}
