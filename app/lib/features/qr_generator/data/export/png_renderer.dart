import 'dart:typed_data';

import '../../domain/qr_matrix.dart';
import '../../domain/qr_style.dart';
import 'png_writer.dart';
import 'qr_layout.dart';
import 'raster_image.dart';

/// Pixels por módulo em uma imagem de [width] pixels.
///
/// É sempre inteiro, para as bordas ficarem nítidas. A sobra da divisão vira
/// margem, repartida entre os lados; a margem nunca fica menor que 4 módulos.
int pixelsPerModule(int matrixSize, int width) =>
    width ~/ (matrixSize + 2 * quietZoneModules);

/// Lado, em pixels, do quadrado reservado para a imagem do logo.
int logoImagePixels(int matrixSize, double widthFraction, int width) =>
    LogoArea(matrixSize, widthFraction).imageSide *
    pixelsPerModule(matrixSize, width);

/// PNG de [width] por [width] pixels. [logo], se houver, já vem no tamanho
/// final: cabe no quadrado de [logoImagePixels] e é centralizado nele.
Uint8List renderPng({
  required QrMatrix matrix,
  required QrColor codeColor,
  required QrColor backgroundColor,
  required int width,
  double? logoFraction,
  RasterImage? logo,
}) {
  final scale = pixelsPerModule(matrix.size, width);
  final origin = (width - matrix.size * scale) ~/ 2;
  final area = logoFraction == null
      ? null
      : LogoArea(matrix.size, logoFraction);

  final background = Uint8List(width * 3);
  _fill(background, 0, width, backgroundColor);

  var logoLeft = 0;
  var logoTop = 0;
  if (area != null && logo != null) {
    final boxStart = origin + area.imageStart * scale;
    final box = area.imageSide * scale;
    logoLeft = boxStart + (box - logo.width) ~/ 2;
    logoTop = boxStart + (box - logo.height) ~/ 2;
  }

  var cachedModuleRow = -1;
  var cached = background;
  return writePng(
    width: width,
    height: width,
    row: (y) {
      final moduleRow = y < origin ? -1 : (y - origin) ~/ scale;
      if (moduleRow < 0 || moduleRow >= matrix.size) return background;
      if (moduleRow != cachedModuleRow) {
        cachedModuleRow = moduleRow;
        cached = Uint8List.fromList(background);
        for (var column = 0; column < matrix.size; column++) {
          if (!isPainted(matrix, area, moduleRow, column)) continue;
          final x = origin + column * scale;
          _fill(cached, x, x + scale, codeColor);
        }
      }
      if (logo == null || y < logoTop || y >= logoTop + logo.height) {
        return cached;
      }
      final withLogo = Uint8List.fromList(cached);
      _blend(withLogo, logoLeft, logo, y - logoTop, backgroundColor);
      return withLogo;
    },
  );
}

void _fill(Uint8List row, int from, int to, QrColor color) {
  for (var x = from; x < to; x++) {
    row[x * 3] = color.red;
    row[x * 3 + 1] = color.green;
    row[x * 3 + 2] = color.blue;
  }
}

/// Mistura a linha [y] do logo sobre a cor do fundo, conforme a transparência.
void _blend(
  Uint8List row,
  int left,
  RasterImage logo,
  int y,
  QrColor background,
) {
  final under = [background.red, background.green, background.blue];
  var source = y * logo.width * 4;
  for (var x = left; x < left + logo.width; x++, source += 4) {
    final alpha = logo.rgba[source + 3];
    for (var c = 0; c < 3; c++) {
      row[x * 3 + c] =
          (logo.rgba[source + c] * alpha + under[c] * (255 - alpha) + 127) ~/
          255;
    }
  }
}
