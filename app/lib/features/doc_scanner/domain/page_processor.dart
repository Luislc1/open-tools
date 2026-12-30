import 'dart:typed_data';

import '../../../core/result.dart';
import 'scan_page.dart';
import 'scan_task.dart';

export 'scan_page.dart';
export 'scan_task.dart';

/// Largura e altura de uma foto como ela é vista, em pixels.
final class ScanImageSize {
  /// Valores fora das regras são erro de programação: quem lê o arquivo deve
  /// devolver uma falha antes.
  ScanImageSize({required this.width, required this.height}) {
    if (width < 1 || height < 1) {
      throw ArgumentError('A imagem precisa ter largura e altura.');
    }
    // Cada lado primeiro: o produto de dois lados enormes estoura o `int`.
    if (width > maxPixels ||
        height > maxPixels ||
        width > maxPixels ~/ height) {
      throw ArgumentError('A imagem passa do limite de pixels.');
    }
  }

  /// Acima disso, abrir a imagem pode estourar a memória.
  static const maxPixels = 100 * 1000 * 1000;

  final int width;
  final int height;
}

/// Trabalha nos arquivos das páginas sem alterá-los.
///
/// Os caminhos são de arquivos de trabalho, na pasta temporária do app.
abstract interface class PageProcessor {
  /// Maior lado que uma prévia pode ter, como nas miniaturas do PDF.
  static const maxPreviewSide = 2048;

  /// A conferência do `maxSide` de [preview], para toda implementação usar.
  static void checkPreviewSide(int maxSide) =>
      RangeError.checkValueInInterval(maxSide, 1, maxPreviewSide, 'maxSide');

  /// Lê o tamanho pelo cabeçalho, sem decodificar a foto. É a conferência de
  /// uma foto antes de ela entrar na sessão.
  ///
  /// Falhas: [ScanImageRejected], [ScanOutOfMemory] e [ScanOperationFailed].
  Future<Result<ScanImageSize>> inspect(String path);

  /// Os cantos da folha na foto. Sem folha encontrada, ou se o que foi achado
  /// não passar em [ScanCorners.validate], devolve [ScanCorners.full].
  ///
  /// Falhas: [ScanImageRejected], [ScanOutOfMemory], [ScanCancelled] e
  /// [ScanOperationFailed].
  Future<Result<ScanCorners>> detectCorners(
    String path, {
    ScanCancellation? cancellation,
  });

  /// A página recortada, girada e filtrada, reduzida para o maior lado ter até
  /// [maxSide] pixels, sem metadados. A prévia nunca é ampliada: o maior lado
  /// dela também não passa do maior lado da foto. [maxSide] menor que um ou
  /// acima de [maxPreviewSide] é erro de programação.
  ///
  /// Falhas: [ScanImageRejected], [ScanOutOfMemory], [ScanCancelled] e
  /// [ScanOperationFailed].
  Future<Result<Uint8List>> preview(
    ScanPage page, {
    required int maxSide,
    ScanCancellation? cancellation,
  });

  /// Apaga arquivos de trabalho que não vão mais ser usados. Não falha: o que
  /// sobrar sai na próxima abertura.
  Future<void> discard(List<String> paths);
}
