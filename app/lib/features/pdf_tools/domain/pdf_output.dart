/// Arquivo temporário que o app gerou, com o nome sugerido para salvar.
final class PdfOutput {
  const PdfOutput({required this.path, required this.name});

  final String path;

  /// Com a extensão, montado por `pdfFileName` ou `SplitPlan.fileNames`. É só
  /// a sugestão para a folha do iOS, e não faz parte de [path]. Não vai para
  /// log.
  final String name;
}
