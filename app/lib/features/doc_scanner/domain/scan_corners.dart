import 'dart:math';

import '../../../core/result.dart';
import 'scan_failure.dart';

export 'scan_failure.dart';

/// Um ponto da imagem, em frações dela: `x` de 0 (esquerda) a 1 (direita) e
/// `y` de 0 (topo) a 1 (base). Assim não depende da resolução.
///
/// A origem é o canto superior esquerdo da imagem como ela é vista, já com a
/// orientação da foto aplicada.
///
/// Pode estar fora da imagem, como o dedo que arrasta uma alça: quem recusa é
/// `ScanCorners`.
final class ScanPoint {
  const ScanPoint(this.x, this.y);

  final double x;
  final double y;

  @override
  bool operator ==(Object other) =>
      other is ScanPoint && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);
}

/// Os cantos, na ordem em que são guardados: sentido horário a partir do
/// superior esquerdo.
enum ScanCorner { topLeft, topRight, bottomRight, bottomLeft }

/// O recorte de uma página. Só existe válido: os quatro cantos estão dentro da
/// imagem, formam um quadrilátero convexo na ordem de [ScanCorner] e respeitam
/// o tamanho mínimo.
final class ScanCorners {
  const ScanCorners._(
    this.topLeft,
    this.topRight,
    this.bottomRight,
    this.bottomLeft,
  );

  /// A imagem inteira, usada quando nenhuma folha é encontrada.
  static const full = ScanCorners._(
    ScanPoint(0, 0),
    ScanPoint(1, 0),
    ScanPoint(1, 1),
    ScanPoint(0, 1),
  );

  /// Menor lado, em fração da imagem.
  static const minSide = 0.05;

  /// Menor área, em fração da área da imagem.
  static const minArea = 0.01;

  /// Folga para o erro de arredondamento.
  static const _epsilon = 1e-9;

  /// A ordem rodada não é detectada aqui: quatro cantos certos, no sentido
  /// horário, mas começando de outro canto, passam e a página sai girada. Quem
  /// encontra os cantos, como o `PageProcessor.detectCorners`, deve entregá-los
  /// a partir do superior esquerdo.
  ///
  /// Falhas: [InvalidCorners].
  static Result<ScanCorners> validate({
    required ScanPoint topLeft,
    required ScanPoint topRight,
    required ScanPoint bottomRight,
    required ScanPoint bottomLeft,
  }) {
    final corners = ScanCorners._(topLeft, topRight, bottomRight, bottomLeft);
    final problem = _problemOf(corners.points);
    return problem == null ? Ok(corners) : Err(InvalidCorners(problem));
  }

  final ScanPoint topLeft;
  final ScanPoint topRight;
  final ScanPoint bottomRight;
  final ScanPoint bottomLeft;

  /// Na ordem de [ScanCorner].
  List<ScanPoint> get points => [topLeft, topRight, bottomRight, bottomLeft];

  ScanPoint operator [](ScanCorner corner) => points[corner.index];

  /// O recorte com [corner] em [to]. Com `Err`, este recorte continua valendo.
  /// Falhas: [InvalidCorners].
  Result<ScanCorners> move(ScanCorner corner, ScanPoint to) {
    final next = points..[corner.index] = to;
    return validate(
      topLeft: next[0],
      topRight: next[1],
      bottomRight: next[2],
      bottomLeft: next[3],
    );
  }

  static CornerProblem? _problemOf(List<ScanPoint> points) {
    // Escrito assim para que `NaN` também fique de fora.
    bool inside(double value) => value >= 0 && value <= 1;
    if (!points.every((p) => inside(p.x) && inside(p.y))) {
      return CornerProblem.outsideImage;
    }

    var doubleArea = 0.0;
    var convex = true;
    for (var i = 0; i < 4; i++) {
      final a = points[i];
      final b = points[(i + 1) % 4];
      final c = points[(i + 2) % 4];
      final side = sqrt(pow(b.x - a.x, 2) + pow(b.y - a.y, 2));
      if (side < minSide - _epsilon) return CornerProblem.tooSmall;
      // Com `y` para baixo, o sentido horário vira sempre para o lado positivo.
      final turn = (b.x - a.x) * (c.y - b.y) - (b.y - a.y) * (c.x - b.x);
      if (turn <= _epsilon) convex = false;
      doubleArea += a.x * b.y - b.x * a.y;
    }
    if (!convex) return CornerProblem.notConvex;
    if (doubleArea / 2 < minArea - _epsilon) return CornerProblem.tooSmall;
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is ScanCorners &&
      other.topLeft == topLeft &&
      other.topRight == topRight &&
      other.bottomRight == bottomRight &&
      other.bottomLeft == bottomLeft;

  @override
  int get hashCode => Object.hash(topLeft, topRight, bottomRight, bottomLeft);
}
