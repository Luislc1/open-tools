import 'dart:math';

import '../../domain/scan_export.dart';
import '../scanner.g.dart';

/// Lados do A4 em pé, 210 por 297 mm, em pontos.
const a4ShortSide = 210 * 72 / 25.4;
const a4LongSide = 297 * 72 / 25.4;

/// Maior lado de página que um PDF aceita.
const maxPdfPageSide = 14400.0;

/// Onde a imagem de [width] por [height] pixels fica na página do PDF, com as
/// mesmas regras de "Imagens para PDF", repetidas aqui porque um módulo não
/// importa outro.
PagePlacement scanPagePlacement(int width, int height, ScanPageSize size) {
  final double pageWidth;
  final double pageHeight;
  final double scale;
  switch (size) {
    case ScanPageSize.a4:
      final landscape = width > height;
      pageWidth = landscape ? a4LongSide : a4ShortSide;
      pageHeight = landscape ? a4ShortSide : a4LongSide;
      scale = min(pageWidth / width, pageHeight / height);
    case ScanPageSize.image:
      // Um ponto por pixel, reduzida só se passar do que o PDF aceita.
      scale = min(1.0, maxPdfPageSide / max(width, height));
      pageWidth = width * scale;
      pageHeight = height * scale;
  }
  return PagePlacement(
    pageWidth: pageWidth,
    pageHeight: pageHeight,
    left: (pageWidth - width * scale) / 2,
    top: (pageHeight - height * scale) / 2,
    width: width * scale,
    height: height * scale,
  );
}
