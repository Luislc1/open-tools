import 'picked_file.dart';

export 'picked_file.dart';

/// Item de um PDF que pode se perder ao gerar outro a partir dele.
enum PdfFeature { signature, form, bookmarks, links }

/// Um PDF que o app consegue usar. Senha, restrição ou dano são falhas da
/// leitura, e não chegam a virar `PdfSource`.
final class PdfSource {
  /// Acima disso, o app recusa o arquivo.
  static const maxPageCount = 5000;

  /// Valores fora das regras são erro de programação: quem lê o arquivo deve
  /// devolver uma falha antes.
  PdfSource({
    required this.file,
    required this.pageCount,
    required this.sizeInBytes,
    Set<PdfFeature> features = const {},
  }) : features = Set.unmodifiable(features) {
    RangeError.checkNotNegative(sizeInBytes, 'sizeInBytes');
    RangeError.checkValueInInterval(pageCount, 1, maxPageCount, 'pageCount');
  }

  final PickedFile file;
  final int pageCount;
  final int sizeInBytes;

  /// O que o arquivo tem, e não o que vai se perder: isso depende da operação.
  final Set<PdfFeature> features;

  String get name => file.name;
}
