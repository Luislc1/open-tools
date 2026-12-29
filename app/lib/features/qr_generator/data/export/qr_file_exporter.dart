import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import '../../../../core/result.dart';
import '../../../../core/sharing/temporary_exported_files.dart';
import '../../domain/qr_exporter.dart';
import '../../domain/qr_matrix.dart';
import '../../domain/qr_style.dart';
import 'logo_decoder.dart';
import 'png_renderer.dart';
import 'raster_image.dart';
import 'svg_renderer.dart';

/// [QrExporter] que grava o arquivo em uma pasta temporária do app. O descarte
/// vem de [TemporaryExportedFiles].
///
/// O nome não diz nada sobre o conteúdo. O desenho roda em outro isolate; só a
/// decodificação do logo passa pelo principal (ver [decodeLogo]).
final class QrFileExporter extends TemporaryExportedFiles
    implements QrExporter {
  /// [directory] devolve a pasta dos arquivos exportados, que pode ainda não
  /// existir. Use uma pasta só para isso.
  QrFileExporter({required super.directory, super.sharedFileGrace, super.now})
    : super(owns: _ownName.hasMatch);

  /// A menor e a maior largura oferecidas na tela de exportação. Outra largura
  /// é erro de programação.
  static const minWidth = 512;
  static const maxWidth = 4096;

  /// Lado máximo do logo embutido no SVG.
  static const _svgLogoSide = 1024;

  static const _prefix = 'qrcode-';

  /// Os nomes que [_write] cria, com ou sem o `.part` do arquivo provisório.
  static final _ownName = RegExp(
    '^$_prefix[0-9a-f]{16}\\.(png|svg)(\\.part)?\$',
  );

  /// "Sem espaço no dispositivo", no iOS, no macOS e no Linux.
  static const _noSpaceLeft = 28;

  final _random = Random.secure();

  @override
  Future<Result<ExportedFile>> export({
    required QrMatrix matrix,
    required QrStyle style,
    required QrExportFormat format,
    required int width,
  }) async {
    RangeError.checkValueInInterval(width, minWidth, maxWidth, 'width');
    await waitForCleanup();
    try {
      final logo = style.logo;
      RasterImage? raster;
      if (logo != null) {
        final png = format == QrExportFormat.png;
        raster = await decodeLogo(
          logo.image,
          box: png
              ? logoImagePixels(matrix.size, logo.widthFraction, width)
              : _svgLogoSide,
          enlarge: png,
        );
        if (raster == null) return const Err(ExportInvalidLogo());
      }
      final bytes = await _render(
        format,
        matrix,
        style.codeColor,
        style.backgroundColor,
        width,
        logo?.widthFraction,
        raster,
      );
      final path = await _write(bytes, format);
      return Ok(ExportedFile(path: path, format: format));
    } on FileSystemException catch (error) {
      return Err(
        error.osError?.errorCode == _noSpaceLeft
            ? const ExportOutOfSpace()
            : const ExportWriteFailed(),
      );
    } on Exception {
      return const Err(ExportWriteFailed());
    }
  }

  /// [deleteAll], com a falha no tipo do módulo. Não chame durante uma
  /// exportação.
  Future<Result<void>> deleteExportedFiles() async =>
      await deleteAll() ? const Ok(null) : const Err(ExportWriteFailed());

  // Estático para o isolate receber só os dados, sem levar o exportador junto.
  static Future<Uint8List> _render(
    QrExportFormat format,
    QrMatrix matrix,
    QrColor codeColor,
    QrColor backgroundColor,
    int width,
    double? logoFraction,
    RasterImage? logo,
  ) => Isolate.run(() {
    final render = switch (format) {
      QrExportFormat.png => renderPng,
      QrExportFormat.svg => renderSvg,
    };
    return render(
      matrix: matrix,
      codeColor: codeColor,
      backgroundColor: backgroundColor,
      width: width,
      logoFraction: logoFraction,
      logo: logo,
    );
  });

  /// Grava em um arquivo provisório e só então dá o nome final, para nunca
  /// sobrar um arquivo pela metade.
  Future<String> _write(Uint8List bytes, QrExportFormat format) async {
    final folder = await (await directory()).create(recursive: true);
    final id = [
      for (var i = 0; i < 8; i++)
        _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
    final path = '${folder.path}/$_prefix$id.${format.name}';
    final partial = File('$path.part');
    try {
      await partial.writeAsBytes(bytes, flush: true);
      await partial.rename(path);
    } on FileSystemException {
      try {
        await partial.delete();
      } on FileSystemException {
        // Nem chegou a ser criado. A falha que importa é a da gravação.
      }
      rethrow;
    }
    return path;
  }
}
