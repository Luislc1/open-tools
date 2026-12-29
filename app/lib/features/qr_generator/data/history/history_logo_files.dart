import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import '../../domain/qr_style.dart';
import '../export/logo_decoder.dart';
import '../export/png_writer.dart';
import '../export/raster_image.dart';
import '../logo/gallery_logo_picker.dart';

/// Os arquivos de logo do histórico, em `<pasta privada>/logos/`.
///
/// No banco fica só o caminho relativo, porque o iOS muda o da pasta.
final class HistoryLogoFiles {
  const HistoryLogoFiles(this._root);

  static const folder = 'logos';

  static final _relative = RegExp('^$folder/[A-Za-z0-9_-]+\\.png\$');

  /// A pasta privada.
  final String _root;

  String get _directory => '$_root/$folder';

  static String pathFor(String id) => '$folder/$id.png';

  /// A imagem refeita só com os pixels, sem metadados, ou `null` se
  /// [decodeLogo] a recusar.
  static Future<Uint8List?> clean(LogoImage logo) async {
    final raster = await decodeLogo(
      logo,
      box: GalleryLogoPicker.maxSide,
      enlarge: false,
    );
    return raster == null ? null : _encode(raster);
  }

  // Estático para o isolate receber só os pixels.
  static Future<Uint8List> _encode(RasterImage raster) => Isolate.run(() {
    final RasterImage(:width, :height, :rgba) = raster;
    return writePng(
      width: width,
      height: height,
      alpha: true,
      row: (y) =>
          Uint8List.sublistView(rgba, y * width * 4, (y + 1) * width * 4),
    );
  });

  /// Lança [FileSystemException] se não der para gravar.
  Future<void> write(String id, Uint8List png) async {
    // Um atalho no lugar da pasta levaria o arquivo para fora dela.
    if (await _type(_directory) == FileSystemEntityType.link) {
      await Link(_directory).delete();
    }
    await Directory(_directory).create();
    await File('$_root/${pathFor(id)}').writeAsBytes(png, flush: true);
  }

  /// O arquivo apontado por [relativePath], já validado, ou `null` se o caminho
  /// sair de `logos/` ou o arquivo faltar, não abrir ou não for uma imagem.
  Future<LogoImage?> read(Object? relativePath) async {
    if (relativePath is! String || !_relative.hasMatch(relativePath)) {
      return null;
    }
    final path = '$_root/$relativePath';
    try {
      if (await _type(_directory) != FileSystemEntityType.directory ||
          await _type(path) != FileSystemEntityType.file) {
        return null;
      }
      final file = File(path);
      if (await file.length() > maxLogoBytes) return null;
      final png = await clean(
        LogoImage(bytes: await file.readAsBytes(), format: LogoFormat.png),
      );
      return png == null ? null : LogoImage(bytes: png, format: LogoFormat.png);
    } on FileSystemException {
      return null;
    }
  }

  /// Apaga tudo de `logos/` que não estiver em [keep], que tem caminhos
  /// relativos. Lança [FileSystemException] se algo não puder ser apagado.
  Future<void> deleteExcept(Set<String?> keep) async {
    final type = await _type(_directory);
    if (type == FileSystemEntityType.link) {
      await Link(_directory).delete();
    }
    if (type != FileSystemEntityType.directory) return;
    final directory = Directory(_directory);
    for (final entity in await directory.list(followLinks: false).toList()) {
      final name = entity.path.substring(directory.path.length + 1);
      if (!keep.contains('$folder/$name')) {
        await entity.delete(recursive: true);
      }
    }
  }

  static Future<FileSystemEntityType> _type(String path) =>
      FileSystemEntity.type(path, followLinks: false);
}
