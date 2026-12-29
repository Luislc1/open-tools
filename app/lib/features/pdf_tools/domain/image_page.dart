import 'dart:math';

import 'picked_file.dart';

export 'picked_file.dart';

/// Uma imagem que o app consegue pôr no PDF.
final class PdfImage {
  /// Acima disso, abrir a imagem pode estourar a memória.
  static const maxPixels = 100 * 1000 * 1000;

  /// Valores fora das regras são erro de programação: quem lê o arquivo deve
  /// devolver uma falha antes.
  PdfImage({
    required this.file,
    required this.pixelWidth,
    required this.pixelHeight,
    this.exifOrientation = 1,
  }) {
    if (pixelWidth < 1 || pixelHeight < 1) {
      throw ArgumentError('A imagem precisa ter largura e altura.');
    }
    if (pixelWidth * pixelHeight > maxPixels) {
      throw ArgumentError('A imagem passa do limite de pixels.');
    }
    RangeError.checkValueInInterval(exifOrientation, 1, 8, 'exifOrientation');
  }

  final PickedFile file;

  /// Largura e altura como estão gravadas, antes da orientação.
  final int pixelWidth;
  final int pixelHeight;

  /// Marca EXIF de 1 a 8. Quem não tem usa 1.
  final int exifOrientation;

  /// De 5 a 8, a foto é exibida deitada em relação ao que foi gravado.
  bool get _swapsSides => exifOrientation >= 5;

  /// Largura e altura como a foto é vista.
  int get width => _swapsSides ? pixelHeight : pixelWidth;
  int get height => _swapsSides ? pixelWidth : pixelHeight;
}

enum ImagePageSize { a4, image }

/// Onde uma imagem fica na sua página. Medidas em pontos (1/72 de polegada).
///
/// A imagem, já na orientação em que é vista, ocupa o retângulo de [left],
/// [top], [width] e [height], inteira e sem distorção.
final class ImagePageLayout {
  const ImagePageLayout._({
    required this.image,
    required this.pageWidth,
    required this.pageHeight,
    required this.width,
    required this.height,
  });

  /// Lados do A4 em pé: 210 por 297 mm.
  static const a4ShortSide = 210 * 72 / 25.4;
  static const a4LongSide = 297 * 72 / 25.4;

  /// Maior lado de página que um PDF aceita.
  static const maxPageSide = 14400.0;

  /// Com [ImagePageSize.a4], a folha deita quando a imagem é mais larga que
  /// alta, e a imagem cresce ou encolhe até encostar em dois lados, centrada.
  ///
  /// Com [ImagePageSize.image], a página tem o tamanho da imagem, a um ponto
  /// por pixel, reduzida só se passar de [maxPageSide].
  factory ImagePageLayout.of(PdfImage image, ImagePageSize size) {
    final imageWidth = image.width.toDouble();
    final imageHeight = image.height.toDouble();
    switch (size) {
      case ImagePageSize.a4:
        final landscape = imageWidth > imageHeight;
        final pageWidth = landscape ? a4LongSide : a4ShortSide;
        final pageHeight = landscape ? a4ShortSide : a4LongSide;
        final scale = min(pageWidth / imageWidth, pageHeight / imageHeight);
        return ImagePageLayout._(
          image: image,
          pageWidth: pageWidth,
          pageHeight: pageHeight,
          width: imageWidth * scale,
          height: imageHeight * scale,
        );
      case ImagePageSize.image:
        final scale = min(1.0, maxPageSide / max(imageWidth, imageHeight));
        return ImagePageLayout._(
          image: image,
          pageWidth: imageWidth * scale,
          pageHeight: imageHeight * scale,
          width: imageWidth * scale,
          height: imageHeight * scale,
        );
    }
  }

  final PdfImage image;
  final double pageWidth;
  final double pageHeight;
  final double width;
  final double height;

  double get left => (pageWidth - width) / 2;
  double get top => (pageHeight - height) / 2;
}
