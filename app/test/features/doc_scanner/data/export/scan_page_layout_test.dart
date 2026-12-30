import 'package:app/features/doc_scanner/data/export/scan_page_layout.dart';
import 'package:app/features/doc_scanner/domain/scan_export.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('A4 em pé, com a imagem centrada encostando em dois lados', () {
    final page = scanPagePlacement(1000, 2000, ScanPageSize.a4);

    expect((page.pageWidth, page.pageHeight), (a4ShortSide, a4LongSide));
    expect(page.height, closeTo(a4LongSide, 1e-9));
    expect(page.width, closeTo(a4LongSide / 2, 1e-9));
    expect(page.left, closeTo((a4ShortSide - a4LongSide / 2) / 2, 1e-9));
    expect(page.top, closeTo(0, 1e-9));
  });

  test('A4 deita quando a imagem é mais larga que alta', () {
    final page = scanPagePlacement(200, 100, ScanPageSize.a4);

    expect((page.pageWidth, page.pageHeight), (a4LongSide, a4ShortSide));
    expect(page.width, closeTo(a4LongSide, 1e-9));
  });

  test('no tamanho da imagem, um ponto por pixel', () {
    final page = scanPagePlacement(3000, 4000, ScanPageSize.image);

    expect((page.pageWidth, page.pageHeight), (3000, 4000));
    expect((page.left, page.top), (0, 0));
  });

  test('no tamanho da imagem, reduz o que passa do limite do PDF', () {
    final page = scanPagePlacement(28800, 100, ScanPageSize.image);

    expect((page.pageWidth, page.pageHeight), (maxPdfPageSide, 50));
  });
}
