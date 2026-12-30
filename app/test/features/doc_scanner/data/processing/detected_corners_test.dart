import 'package:app/features/doc_scanner/data/processing/detected_corners.dart';
import 'package:app/features/doc_scanner/domain/scan_corners.dart';
import 'package:flutter_test/flutter_test.dart';

/// Os pontos como o Vision os dá, com a origem embaixo à esquerda.
List<double> _vision(List<(double, double)> seen) => [
  for (final (x, y) in seen) ...[x, 1 - y],
];

void _expectPoints(ScanCorners corners, List<(double, double)> expected) {
  for (final (i, (x, y)) in expected.indexed) {
    expect(corners.points[i].x, closeTo(x, 1e-9), reason: 'x do canto $i');
    expect(corners.points[i].y, closeTo(y, 1e-9), reason: 'y do canto $i');
  }
}

void main() {
  // Sem simetria: trocar dois cantos ou esquecer de inverter o `y` aparece.
  const sheet = [(0.25, 0.10), (0.72, 0.16), (0.80, 0.92), (0.18, 0.86)];

  test('inverte o eixo vertical e mantém a ordem', () {
    _expectPoints(detectedCorners(_vision(sheet)), sheet);
  });

  test('ordena o que vier rodado, embaralhado ou ao contrário', () {
    for (final order in [
      [1, 2, 3, 0],
      [3, 2, 1, 0],
      [2, 0, 3, 1],
    ]) {
      _expectPoints(
        detectedCorners(_vision([for (final i in order) sheet[i]])),
        sheet,
      );
    }
  });

  test('folha muito inclinada começa pelo canto de cima à esquerda', () {
    const tilted = [(0.4, 0.1), (0.9, 0.4), (0.6, 0.9), (0.1, 0.5)];

    _expectPoints(
      detectedCorners(_vision([tilted[2], tilted[3], tilted[0], tilted[1]])),
      tilted,
    );
  });

  test('limita o que passa um pouco da imagem', () {
    _expectPoints(
      detectedCorners(
        _vision([(-0.001, -0.002), (1.001, 0.1), (0.9, 1.004), (0.05, 0.9)]),
      ),
      [(0, 0), (1, 0.1), (0.9, 1), (0.05, 0.9)],
    );
  });

  test('quatro pontos quase nos cantos da foto são a imagem inteira', () {
    expect(
      detectedCorners(
        _vision([(0.007, 0.01), (0.99, 0.004), (1, 0.98), (0.03, 0.97)]),
      ),
      ScanCorners.full,
    );
  });

  test('um canto longe da borda mantém o recorte', () {
    const almost = [(0.01, 0.01), (0.99, 0.01), (0.99, 0.99), (0.01, 0.9)];

    _expectPoints(detectedCorners(_vision(almost)), almost);
  });

  test('sem folha, ou com o que não vale, é a imagem inteira', () {
    for (final values in [
      <double>[],
      [0.1, 0.2],
      _vision([(0.1, 0.1), (double.nan, 0.1), (0.9, 0.9), (0.1, 0.9)]),
      // Pequena demais.
      _vision([(0.5, 0.5), (0.51, 0.5), (0.51, 0.51), (0.5, 0.51)]),
      // Um canto para dentro.
      _vision([(0.1, 0.1), (0.9, 0.1), (0.3, 0.3), (0.1, 0.9)]),
    ]) {
      expect(detectedCorners(values), ScanCorners.full, reason: '$values');
    }
  });
}
