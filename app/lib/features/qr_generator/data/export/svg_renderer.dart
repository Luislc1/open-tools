import 'dart:convert';
import 'dart:typed_data';

import '../../domain/qr_matrix.dart';
import '../../domain/qr_style.dart';
import 'png_writer.dart';
import 'qr_layout.dart';
import 'raster_image.dart';

/// SVG com uma unidade do `viewBox` por módulo, sem título nem metadados.
///
/// Os módulos escuros formam um só `path`, preenchido de uma vez, para não
/// aparecerem linhas entre eles ao ampliar. Sob a área do logo nada é
/// desenhado, e sobra o fundo.
Uint8List renderSvg({
  required QrMatrix matrix,
  required QrColor codeColor,
  required QrColor backgroundColor,
  required int width,
  double? logoFraction,
  RasterImage? logo,
}) {
  final side = matrix.size + 2 * quietZoneModules;
  final area = logoFraction == null
      ? null
      : LogoArea(matrix.size, logoFraction);

  final path = StringBuffer();
  for (var row = 0; row < matrix.size; row++) {
    var column = 0;
    while (column < matrix.size) {
      if (!isPainted(matrix, area, row, column)) {
        column++;
        continue;
      }
      final start = column;
      while (column < matrix.size && isPainted(matrix, area, row, column)) {
        column++;
      }
      final run = column - start;
      path.write(
        'M${start + quietZoneModules} ${row + quietZoneModules}'
        'h${run}v1h-${run}z',
      );
    }
  }

  final svg = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
    ..writeln(
      '<svg xmlns="http://www.w3.org/2000/svg" '
      'xmlns:xlink="http://www.w3.org/1999/xlink" '
      'width="$width" height="$width" viewBox="0 0 $side $side">',
    )
    ..writeln(
      '<rect width="$side" height="$side" fill="${backgroundColor.hex}" '
      'shape-rendering="crispEdges"/>',
    )
    ..writeln(
      '<path fill="${codeColor.hex}" shape-rendering="crispEdges" d="$path"/>',
    );
  if (area != null && logo != null) {
    final png = writePng(
      width: logo.width,
      height: logo.height,
      alpha: true,
      row: (y) => Uint8List.sublistView(
        logo.rgba,
        y * logo.width * 4,
        (y + 1) * logo.width * 4,
      ),
    );
    final start = area.imageStart + quietZoneModules;
    // `xlink:href` porque programas mais antigos não leem o `href` do SVG 2.
    svg.writeln(
      '<image x="$start" y="$start" width="${area.imageSide}" '
      'height="${area.imageSide}" preserveAspectRatio="xMidYMid meet" '
      'xlink:href="data:image/png;base64,${base64Encode(png)}"/>',
    );
  }
  svg.writeln('</svg>');
  return utf8.encode(svg.toString());
}
