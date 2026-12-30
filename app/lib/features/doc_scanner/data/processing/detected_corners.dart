import 'dart:math';

import '../../../../core/result.dart';
import '../../domain/scan_corners.dart';

/// O recorte a partir do que o Vision achou: [values] são `x` e `y` dos quatro
/// cantos, com a origem **embaixo** à esquerda, ou nada, sem folha.
///
/// O Vision pode chamar de "superior esquerdo" o canto do texto, e não o da
/// imagem, e passar um pouco da borda. Aqui os pontos são limitados à imagem,
/// postos no sentido horário e começam pelo mais perto do canto superior
/// esquerdo dela. Se o que sobrar não passar em [ScanCorners.validate], vale a
/// imagem inteira.
ScanCorners detectedCorners(List<double> values) {
  if (values.length != 8 || !values.every((value) => value.isFinite)) {
    return ScanCorners.full;
  }
  final points = [
    for (var i = 0; i < 8; i += 2)
      ScanPoint(values[i].clamp(0.0, 1.0), (1 - values[i + 1]).clamp(0.0, 1.0)),
  ];
  final x = points.fold(0.0, (sum, p) => sum + p.x) / 4;
  final y = points.fold(0.0, (sum, p) => sum + p.y) / 4;
  // Com `y` para baixo, o ângulo crescente anda no sentido horário.
  double angle(ScanPoint p) => atan2(p.y - y, p.x - x);
  points.sort((a, b) => angle(a).compareTo(angle(b)));
  var first = 0;
  for (var i = 1; i < 4; i++) {
    if (points[i].x + points[i].y < points[first].x + points[first].y) {
      first = i;
    }
  }
  ScanPoint at(int offset) => points[(first + offset) % 4];
  return switch (ScanCorners.validate(
    topLeft: at(0),
    topRight: at(1),
    bottomRight: at(2),
    bottomLeft: at(3),
  )) {
    Ok(:final value) => value,
    Err() => ScanCorners.full,
  };
}
