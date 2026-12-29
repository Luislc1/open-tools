import '../../domain/qr_matrix.dart';

/// Margem em volta do código, em módulos, em cada lado.
const quietZoneModules = 4;

/// Onde fica o logo, em módulos da matriz (sem a margem).
///
/// A área lisa é um quadrado de módulos inteiros, centralizado, que ocupa no
/// máximo a fração pedida da largura do código. A imagem fica dentro dela, com
/// um módulo de respiro em cada lado. Em um código de 37 módulos e fração de
/// 25%, são 9 de área e 7 de imagem, como no desenho.
final class LogoArea {
  factory LogoArea(int matrixSize, double widthFraction) {
    var side = (matrixSize * widthFraction).floor();
    // Para centralizar em módulos inteiros, a paridade é a da matriz.
    if ((matrixSize - side).isOdd) side--;
    // O mínimo que ainda deixa um módulo para a imagem.
    final minimum = matrixSize.isOdd ? 3 : 4;
    if (side < minimum) side = minimum;
    return LogoArea._((matrixSize - side) ~/ 2, side);
  }

  const LogoArea._(this.start, this.side);

  /// Primeira linha e primeira coluna da área lisa.
  final int start;

  /// Lado da área lisa.
  final int side;

  int get imageStart => start + 1;
  int get imageSide => side - 2;

  bool covers(int row, int column) =>
      row >= start &&
      row < start + side &&
      column >= start &&
      column < start + side;
}

/// Se o módulo deve ser pintado com a cor do código.
bool isPainted(QrMatrix matrix, LogoArea? logo, int row, int column) =>
    matrix.isDark(row, column) && !(logo?.covers(row, column) ?? false);
