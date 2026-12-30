import 'package:app/core/result.dart';
import 'package:app/features/doc_scanner/domain/scan_corners.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/results.dart';

Result<ScanCorners> corners(List<(double, double)> p) => ScanCorners.validate(
  topLeft: ScanPoint(p[0].$1, p[0].$2),
  topRight: ScanPoint(p[1].$1, p[1].$2),
  bottomRight: ScanPoint(p[2].$1, p[2].$2),
  bottomLeft: ScanPoint(p[3].$1, p[3].$2),
);

CornerProblem problem(List<(double, double)> p) =>
    (err(corners(p)) as InvalidCorners).problem;

void main() {
  test('o recorte inteiro segue a ordem horária e é válido', () {
    const full = ScanCorners.full;
    expect(full.points, const [
      ScanPoint(0, 0),
      ScanPoint(1, 0),
      ScanPoint(1, 1),
      ScanPoint(0, 1),
    ]);
    expect(ok(corners([(0, 0), (1, 0), (1, 1), (0, 1)])), full);
    expect(full[ScanCorner.bottomRight], const ScanPoint(1, 1));
  });

  test('aceita uma folha em perspectiva', () {
    final value = ok(
      corners([(0.2, 0.1), (0.8, 0.15), (0.95, 0.9), (0.05, 0.85)]),
    );
    expect(value.topRight, const ScanPoint(0.8, 0.15));
  });

  test('recusa canto fora da imagem', () {
    for (final outside in [
      (-0.001, 0.0),
      (0.0, -0.001),
      (1.001, 0.0),
      (0.0, 1.001),
      (double.nan, 0.0),
      (0.0, double.infinity),
    ]) {
      expect(
        problem([outside, (1, 0), (1, 1), (0, 1)]),
        CornerProblem.outsideImage,
        reason: '$outside',
      );
    }
  });

  test('recusa lados cruzados', () {
    expect(problem([(0, 0), (1, 1), (1, 0), (0, 1)]), CornerProblem.notConvex);
  });

  test('recusa canto para dentro e três cantos em linha', () {
    expect(
      problem([(0, 0), (1, 0), (0.3, 0.3), (0, 1)]),
      CornerProblem.notConvex,
    );
    expect(
      problem([(0, 0), (0.5, 0), (1, 0), (0, 1)]),
      CornerProblem.notConvex,
    );
  });

  test('recusa a ordem invertida, que espelharia a página', () {
    expect(problem([(0, 0), (0, 1), (1, 1), (1, 0)]), CornerProblem.notConvex);
  });

  test('o lado mínimo vale no limite e não abaixo dele', () {
    // Retângulo de 0,05 por 0,2: a área é exatamente a mínima.
    expect(
      corners([(0.1, 0.1), (0.15, 0.1), (0.15, 0.3), (0.1, 0.3)]),
      isA<Ok<ScanCorners>>(),
    );
    expect(
      problem([(0.1, 0.1), (0.149, 0.1), (0.149, 0.9), (0.1, 0.9)]),
      CornerProblem.tooSmall,
    );
  });

  test('a área mínima vale no limite e não abaixo dela', () {
    expect(
      corners([(0.2, 0.2), (0.3, 0.2), (0.3, 0.3), (0.2, 0.3)]),
      isA<Ok<ScanCorners>>(),
    );
    expect(
      problem([(0.2, 0.2), (0.29, 0.2), (0.29, 0.29), (0.2, 0.29)]),
      CornerProblem.tooSmall,
    );
  });

  test('cantos no mesmo ponto são pequenos demais', () {
    expect(
      problem([(0.5, 0.5), (0.5, 0.5), (0.5, 0.5), (0.5, 0.5)]),
      CornerProblem.tooSmall,
    );
  });

  test('mover um canto devolve outro recorte', () {
    final moved = ok(
      ScanCorners.full.move(ScanCorner.topLeft, const ScanPoint(0.1, 0.2)),
    );
    expect(moved.topLeft, const ScanPoint(0.1, 0.2));
    expect(moved.bottomRight, ScanCorners.full.bottomRight);
    expect(moved, isNot(ScanCorners.full));
  });

  test('mover para um lugar inválido diz o motivo e não muda o recorte', () {
    const before = ScanCorners.full;
    final failure = err(before.move(ScanCorner.topLeft, const ScanPoint(2, 0)));
    expect((failure as InvalidCorners).problem, CornerProblem.outsideImage);
    expect(before.topLeft, const ScanPoint(0, 0));
  });
}
