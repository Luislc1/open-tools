enum QrExportFormat { png, svg }

/// Arquivo temporário criado pela exportação.
final class ExportedFile {
  const ExportedFile({required this.path, required this.format});

  final String path;
  final QrExportFormat format;
}
