/// Cópia de trabalho de um arquivo que a pessoa escolheu. O original nunca é
/// tocado.
///
/// [name] é dado da pessoa e não pode ir para log.
final class PickedFile {
  const PickedFile({required this.path, required this.name});

  final String path;

  /// Nome do arquivo original, com a extensão.
  final String name;
}
