/// Leitor das versões 1 e 2 com correção alta (um só bloco de dados), escrito à
/// parte do pacote `qr`, a partir do padrão ISO/IEC 18004. Não corrige erros.
library;

import 'package:app/features/qr_generator/domain/qr_matrix.dart';

const ecHigh = 2; // os dois bits do nível H
const modeNumeric = 1;
const modeAlphanumeric = 2;
const modeByte = 4;

typedef SmallQr = ({
  int version,
  int errorCorrection,
  int mode,
  List<int> data,
});

SmallQr readSmallQr(QrMatrix matrix) {
  final size = matrix.size;
  final version = (size - 17) ~/ 4;
  if (version > 2) throw UnsupportedError('Só as versões 1 e 2');

  var format = 0;
  for (final (row, column) in [
    for (var c = 0; c <= 5; c++) (8, c),
    (8, 7),
    (8, 8),
    (7, 8),
    for (var r = 5; r >= 0; r--) (r, 8),
  ]) {
    format = format << 1 | (matrix.isDark(row, column) ? 1 : 0);
  }
  format ^= 0x5412;
  final mask = (format >> 10) & 7;

  bool reserved(int row, int column) =>
      row == 6 ||
      column == 6 ||
      (row <= 8 && column <= 8) ||
      (row <= 8 && column >= size - 8) ||
      (row >= size - 8 && column <= 8) ||
      (version == 2 && row >= 16 && row <= 20 && column >= 16 && column <= 20);

  bool masked(int i, int j) => switch (mask) {
    0 => (i + j) % 2 == 0,
    1 => i % 2 == 0,
    2 => j % 3 == 0,
    3 => (i + j) % 3 == 0,
    4 => (i ~/ 2 + j ~/ 3) % 2 == 0,
    5 => i * j % 2 + i * j % 3 == 0,
    6 => (i * j % 2 + i * j % 3) % 2 == 0,
    _ => ((i + j) % 2 + i * j % 3) % 2 == 0,
  };

  final bits = <int>[];
  var upward = true;
  for (var right = size - 1; right > 0; right -= 2) {
    if (right == 6) right--;
    for (var step = 0; step < size; step++) {
      final row = upward ? size - 1 - step : step;
      for (final column in [right, right - 1]) {
        if (reserved(row, column)) continue;
        bits.add(matrix.isDark(row, column) != masked(row, column) ? 1 : 0);
      }
    }
    upward = !upward;
  }

  var at = 0;
  int take(int count) {
    var value = 0;
    for (var i = 0; i < count; i++) {
      value = value << 1 | bits[at++];
    }
    return value;
  }

  final mode = take(4);
  final length = take(switch (mode) {
    modeNumeric => 10,
    modeAlphanumeric => 9,
    _ => 8,
  });
  return (
    version: version,
    errorCorrection: format >> 13,
    mode: mode,
    data: mode == modeByte ? [for (var i = 0; i < length; i++) take(8)] : [],
  );
}
