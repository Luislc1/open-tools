import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/pixel_grid.dart';
import '../../domain/qr_matrix.dart';
import '../../domain/qr_style.dart';

/// Margem clara em volta do código na tela, em módulos. O arquivo exportado
/// usa 4.
const qrPreviewMargin = 2;

/// O código, quadrado, na largura disponível. Sem [matrix], os três cantos.
class QrPreview extends StatelessWidget {
  const QrPreview({
    super.key,
    required this.matrix,
    required this.style,
    required this.semanticLabel,
  });

  final QrMatrix? matrix;
  final QrStyle style;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final matrix = this.matrix;
    final logo = style.logo;
    return Semantics(
      container: true,
      image: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio: 1,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final side = constraints.maxWidth;
            if (matrix == null) {
              return PixelGrid(
                finderCorners,
                size: side,
                color: context.colors.control,
              );
            }
            // A área lisa e a imagem, nas medidas do arquivo exportado.
            final module = side / (matrix.size + 2 * qrPreviewMargin);
            final area = logo == null
                ? 0
                : logoAreaModules(matrix.size, logo.widthFraction);
            final logoSide = module * (area - 2);
            return Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: Size.square(side),
                  painter: QrPainter(matrix, style),
                ),
                if (logo != null)
                  Container(
                    width: module * area,
                    height: module * area,
                    color: displayColor(style.backgroundColor),
                    alignment: Alignment.center,
                    child: Image(
                      image: logoProvider(context, logo, logoSide),
                      width: logoSide,
                      height: logoSide,
                      fit: BoxFit.contain,
                      gaplessPlayback: true,
                      errorBuilder: (_, _, _) =>
                          SizedBox.square(dimension: logoSide),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// O lado, em módulos, da área lisa do logo, com o módulo de respiro de cada
/// lado. Repete a conta de `LogoArea`, do exportador, que a apresentação não
/// pode importar; um teste compara as duas.
int logoAreaModules(int matrixSize, double widthFraction) {
  var side = (matrixSize * widthFraction).floor();
  if ((matrixSize - side).isOdd) side--;
  return max(side, matrixSize.isOdd ? 3 : 4);
}

/// O logo decodificado no tamanho em que aparece, e não no da foto.
ImageProvider logoProvider(BuildContext context, QrLogo logo, double side) {
  final pixels = (side * MediaQuery.devicePixelRatioOf(context)).ceil();
  return ResizeImage(
    MemoryImage(logo.image.bytes),
    width: pixels,
    height: pixels,
    policy: ResizeImagePolicy.fit,
  );
}

/// A cor escolhida pela pessoa, que não muda com o tema.
Color displayColor(QrColor color) =>
    Color.fromARGB(0xFF, color.red, color.green, color.blue);

/// Fundo, margem de [qrPreviewMargin] módulos e os módulos escuros.
class QrPainter extends CustomPainter {
  const QrPainter(this.matrix, this.style);

  final QrMatrix matrix;
  final QrStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = displayColor(style.backgroundColor),
    );
    final module = size.width / (matrix.size + 2 * qrPreviewMargin);
    double edge(int index) => (index + qrPreviewMargin) * module;
    // Um só caminho, com os vizinhos da linha unidos, para não sobrar fresta
    // entre os módulos.
    final path = Path();
    for (var row = 0; row < matrix.size; row++) {
      var start = -1;
      for (var column = 0; column <= matrix.size; column++) {
        final dark = column < matrix.size && matrix.isDark(row, column);
        if (dark && start < 0) start = column;
        if (!dark && start >= 0) {
          path.addRect(
            Rect.fromLTRB(edge(start), edge(row), edge(column), edge(row + 1)),
          );
          start = -1;
        }
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = displayColor(style.codeColor)
        ..isAntiAlias = false,
    );
  }

  @override
  bool shouldRepaint(QrPainter old) =>
      old.matrix != matrix || old.style != style;
}
