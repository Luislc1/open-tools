import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import '../../../../core/result.dart';
import '../../domain/exported_files.dart';
import '../../domain/qr_exporter.dart';
import '../../domain/qr_matrix.dart';
import '../../domain/qr_style.dart';
import 'logo_decoder.dart';
import 'png_renderer.dart';
import 'raster_image.dart';
import 'svg_renderer.dart';

/// [QrExporter] que grava o arquivo em uma pasta temporária do app.
///
/// O nome não diz nada sobre o conteúdo. O desenho roda em outro isolate; só a
/// decodificação do logo passa pelo principal (ver [decodeLogo]).
final class QrFileExporter implements QrExporter, ExportedFiles {
  /// [directory] devolve a pasta dos arquivos exportados, que pode ainda não
  /// existir. Use uma pasta só para isso.
  QrFileExporter({
    required this._directory,
    this.sharedFileGrace = const Duration(minutes: 10),
    this._now = DateTime.now,
  });

  /// Quanto um arquivo entregue a outro app ainda fica no aparelho.
  final Duration sharedFileGrace;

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

  final Future<Directory> Function() _directory;
  final DateTime Function() _now;

  /// Os arquivos entregues e até quando ficam.
  final _expiring = <ExportedFile, DateTime>{};
  final _random = Random.secure();

  /// A limpeza em andamento, para ela não apagar um arquivo recém-criado.
  Future<void>? _cleaning;

  @override
  Future<Result<ExportedFile>> export({
    required QrMatrix matrix,
    required QrStyle style,
    required QrExportFormat format,
    required int width,
  }) async {
    RangeError.checkValueInInterval(width, minWidth, maxWidth, 'width');
    await _cleaning;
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

  /// Apaga os arquivos que esta classe criou, inclusive os que ficaram pela
  /// metade se o app foi encerrado no meio. Não chame durante uma exportação.
  ///
  /// Uma falha em um arquivo não impede de apagar os demais; o retorno é `Err`
  /// se algum ficou.
  Future<Result<void>> deleteExportedFiles() {
    final cleaning = _deleteAll();
    _cleaning = cleaning;
    return cleaning;
  }

  Future<Result<void>> _deleteAll() async {
    var left = false;
    try {
      final directory = await _directory();
      if (!await directory.exists()) return const Ok(null);
      await for (final entry in directory.list(followLinks: false)) {
        if (entry is! File || !_ownName.hasMatch(entry.path.split('/').last)) {
          continue;
        }
        try {
          await entry.delete();
        } on PathNotFoundException {
          // Já não existe, que é o que se queria.
        } on FileSystemException {
          left = true;
        }
      }
    } on Exception {
      return const Err(ExportWriteFailed());
    }
    return left ? const Err(ExportWriteFailed()) : const Ok(null);
  }

  @override
  Future<void> discard(ExportedFile file) async {
    if (!_ownName.hasMatch(file.path.split('/').last)) return;
    try {
      await File(file.path).delete();
    } on FileSystemException {
      // Já apagado, ou fica para a limpeza da próxima abertura.
    }
  }

  @override
  void discardLater(ExportedFile file) {
    _expiring[file] = _now().add(sharedFileGrace);
    Timer(sharedFileGrace, () => unawaited(_discardExpiring(file)));
  }

  /// Apaga o que já venceu. Para quando o app volta à frente: com ele
  /// suspenso, o prazo de [discardLater] não corre.
  Future<void> deleteExpiredFiles() async {
    final now = _now();
    for (final file in [
      for (final MapEntry(:key, :value) in _expiring.entries)
        if (!value.isAfter(now)) key,
    ]) {
      await _discardExpiring(file);
    }
  }

  Future<void> _discardExpiring(ExportedFile file) {
    _expiring.remove(file);
    return discard(file);
  }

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
    final directory = await (await _directory()).create(recursive: true);
    final id = [
      for (var i = 0; i < 8; i++)
        _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
    final path = '${directory.path}/$_prefix$id.${format.name}';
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
