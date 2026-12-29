import 'dart:io';
import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/result.dart';
import '../../domain/logo_picker.dart';
import '../../domain/qr_style.dart';
import '../export/logo_decoder.dart';
import '../export/png_writer.dart';
import '../export/raster_image.dart';

/// Abre o seletor de fotos e devolve o caminho da cópia temporária, ou `null`
/// se a pessoa desistir.
typedef PickImagePath = Future<String?> Function();

/// [LogoPicker] da galeria de fotos.
///
/// O que sai daqui é sempre um PNG novo, com no máximo [maxSide] de lado, já na
/// orientação certa e sem EXIF, GPS ou outros metadados. A cópia temporária do
/// seletor é apagada, mesmo quando a imagem é recusada.
final class GalleryLogoPicker implements LogoPicker {
  GalleryLogoPicker({PickImagePath? pickPath})
    : _pickPath = pickPath ?? _fromGallery;

  static const maxSide = 1024;

  /// O seletor já entrega a foto reduzida, para uma imagem de 48 MP não passar
  /// dos limites. O dobro do tamanho final preserva a nitidez.
  static const _pickerSide = 2.0 * maxSide;

  final PickImagePath _pickPath;

  /// No iOS é o `PHPickerViewController`, que não pede permissão de fotos; sem
  /// os metadados completos, o app nunca pede. Uma foto HEIC chega como JPEG.
  static Future<String?> _fromGallery() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: _pickerSide,
      maxHeight: _pickerSide,
      requestFullMetadata: false,
    );
    return file?.path;
  }

  @override
  Future<Result<LogoPick>> pick() async {
    final String? path;
    try {
      path = await _pickPath();
    } on PlatformException catch (error) {
      return switch (error.code) {
        'photo_access_denied' ||
        'photo_access_restricted' => const Err(LogoPermissionDenied()),
        // Outro pedido tomou o lugar deste.
        'multiple_request' => const Ok(LogoPickCancelled()),
        _ => const Err(LogoUnsupportedImage()),
      };
    } on Exception {
      return const Err(LogoUnsupportedImage());
    }
    if (path == null) return const Ok(LogoPickCancelled());

    final file = File(path);
    try {
      final image = await _prepare(file);
      return image == null
          ? const Err(LogoUnsupportedImage())
          : Ok(LogoPicked(image));
    } on Exception {
      return const Err(LogoUnsupportedImage());
    } finally {
      try {
        await file.delete();
      } on FileSystemException {
        // Fica na pasta temporária, que o iOS esvazia.
      }
    }
  }

  /// `null` se a imagem for recusada.
  Future<LogoImage?> _prepare(File file) async {
    if (await file.length() > maxLogoBytes) return null;
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) return null;
    // A assinatura inteira, o APNG e as dimensões são conferidos por
    // [decodeLogo] antes de decodificar.
    final raster = await decodeLogo(
      LogoImage(
        bytes: bytes,
        format: bytes.first == 0x89 ? LogoFormat.png : LogoFormat.jpeg,
      ),
      box: maxSide,
      enlarge: false,
    );
    if (raster == null) return null;
    return LogoImage(bytes: await _encode(raster), format: LogoFormat.png);
  }

  // Estático para o isolate receber só os pixels.
  static Future<Uint8List> _encode(RasterImage raster) => Isolate.run(() {
    final RasterImage(:width, :height, :rgba) = raster;
    var opaque = true;
    for (var i = 3; opaque && i < rgba.length; i += 4) {
      opaque = rgba[i] == 255;
    }
    final line = Uint8List(width * 3);
    return writePng(
      width: width,
      height: height,
      alpha: !opaque,
      row: (y) {
        final start = y * width * 4;
        if (!opaque) {
          return Uint8List.sublistView(rgba, start, start + width * 4);
        }
        // Sem transparência, o arquivo fica menor em RGB.
        for (var x = 0; x < width; x++) {
          line.setRange(x * 3, x * 3 + 3, rgba, start + x * 4);
        }
        return line;
      },
    );
  });
}
