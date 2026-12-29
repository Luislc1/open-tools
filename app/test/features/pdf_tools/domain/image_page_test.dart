import 'package:app/features/pdf_tools/domain/image_page.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

PdfImage image(int width, int height, [int orientation = 1]) => PdfImage(
  file: fakeFile('foto.jpg'),
  pixelWidth: width,
  pixelHeight: height,
  exifOrientation: orientation,
);

/// Inteira dentro da página, centrada e sem distorção.
void expectWhole(ImagePageLayout layout) {
  expect(layout.left, greaterThanOrEqualTo(-1e-9));
  expect(layout.top, greaterThanOrEqualTo(-1e-9));
  expect(layout.left * 2 + layout.width, closeTo(layout.pageWidth, 1e-9));
  expect(layout.top * 2 + layout.height, closeTo(layout.pageHeight, 1e-9));
  expect(
    layout.width / layout.height,
    closeTo(layout.image.width / layout.image.height, 1e-9),
  );
}

void main() {
  const short = ImagePageLayout.a4ShortSide;
  const long = ImagePageLayout.a4LongSide;

  ImagePageLayout a4(PdfImage value) =>
      ImagePageLayout.of(value, ImagePageSize.a4);
  ImagePageLayout own(PdfImage value) =>
      ImagePageLayout.of(value, ImagePageSize.image);

  test('o A4 tem 210 por 297 mm', () {
    expect(short, closeTo(595.28, 0.01));
    expect(long, closeTo(841.89, 0.01));
  });

  test('A4 em pé para imagem alta ou quadrada, deitado para larga', () {
    for (final (width, height, landscape) in [
      (3000, 4000, false),
      (4000, 3000, true),
      (1000, 1000, false),
    ]) {
      final layout = a4(image(width, height));
      expect(layout.pageWidth, landscape ? long : short);
      expect(layout.pageHeight, landscape ? short : long);
      expectWhole(layout);
    }
  });

  test('no A4, a imagem encosta em dois lados, mesmo se for pequena', () {
    for (final value in [
      image(10, 100),
      image(100, 10),
      image(30, 40),
      image(9000, 9000),
    ]) {
      final layout = a4(value);
      expectWhole(layout);
      expect(
        (layout.width - layout.pageWidth).abs() < 1e-9 ||
            (layout.height - layout.pageHeight).abs() < 1e-9,
        isTrue,
      );
    }
  });

  test('de 5 a 8, a orientação troca largura e altura', () {
    for (var orientation = 1; orientation <= 8; orientation++) {
      final value = image(4000, 3000, orientation);
      final turned = orientation >= 5;

      expect(value.width, turned ? 3000 : 4000, reason: '$orientation');
      expect(value.height, turned ? 4000 : 3000, reason: '$orientation');
      expect(a4(value).pageWidth, turned ? short : long);
      expect(own(value).pageWidth, turned ? 3000 : 4000);
      expectWhole(a4(value));
    }
  });

  test('no tamanho da imagem, a página é a imagem', () {
    final layout = own(image(640, 480));

    expect((layout.pageWidth, layout.pageHeight), (640, 480));
    expect((layout.width, layout.height), (640, 480));
    expect((layout.left, layout.top), (0, 0));
  });

  test('reduz só o que passa do maior lado de um PDF', () {
    expect(own(image(14400, 100)).pageWidth, 14400);
    final wide = own(image(28800, 1000));
    expect((wide.pageWidth, wide.pageHeight), (14400, 500));
    final tall = own(image(1000, 28800));
    expect((tall.pageWidth, tall.pageHeight), (500, 14400));
    expectWhole(wide);
    expectWhole(tall);
  });

  test('aceita até 100 megapixels', () {
    expect(image(10000, 10000).width, 10000);
    expect(() => image(10001, 10000), throwsArgumentError);
  });

  test('recusa imagem sem tamanho ou com orientação desconhecida', () {
    expect(() => image(0, 1), throwsArgumentError);
    expect(() => image(1, 0), throwsArgumentError);
    expect(() => image(1, 1, 0), throwsRangeError);
    expect(() => image(1, 1, 9), throwsRangeError);
  });
}
