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
///
/// O app deve usar uma única instância em todas as telas: o plugin entrega o
/// resultado ao pedido mais recente, e não ao que o originou, e é a instância
/// que impede dois pedidos ao mesmo tempo.
final class GalleryLogoPicker implements LogoPicker {
  GalleryLogoPicker({PickImagePath? pickPath, Directory? temporary})
    : _pickPath = pickPath ?? _fromGallery,
      _temporary = temporary ?? Directory.systemTemp;

  /// O começo do nome das cópias que o seletor grava na pasta temporária.
  static const _copyPrefix = 'image_picker_';

  static const maxSide = 1024;

  /// O seletor já entrega a foto reduzida, para uma imagem de 48 MP não passar
  /// dos limites. O dobro do tamanho final preserva a nitidez.
  static const _pickerSide = 2.0 * maxSide;

  final PickImagePath _pickPath;
  final Directory _temporary;

  /// O fim do último pedido da fila.
  Future<void> _last = Future.value();

  /// Um trabalho por vez, na ordem em que foi pedido.
  Future<T> _queued<T>(Future<T> Function() work) {
    final result = _last.then((_) => work());
    _last = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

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

  /// Espera o pedido anterior terminar antes de abrir outro.
  @override
  Future<Result<LogoPick>> pick() => _queued(_pick);

  /// Apaga as cópias do seletor que sobraram, por exemplo se o app foi
  /// encerrado no meio de um pedido. Elas levam o EXIF original, com GPS. Só
  /// toca em arquivos `image_picker_*` da pasta temporária.
  Future<void> deleteLeftoverCopies() => _queued(() async {
    try {
      await for (final entry in _temporary.list(followLinks: false)) {
        if (entry is File &&
            entry.uri.pathSegments.last.startsWith(_copyPrefix)) {
          await _delete(entry);
        }
      }
    } on FileSystemException {
      // Sem a pasta, não há o que apagar.
    }
  });

  static Future<void> _delete(File file) async {
    try {
      await file.delete();
    } on FileSystemException {
      // Fica na pasta temporária, que o iOS esvazia.
    }
  }

  Future<Result<LogoPick>> _pick() async {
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
      await _delete(file);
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
