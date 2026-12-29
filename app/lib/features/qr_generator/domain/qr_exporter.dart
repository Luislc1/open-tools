import '../../../core/failure.dart';
import '../../../core/result.dart';
import 'exported_file.dart';
import 'qr_matrix.dart';
import 'qr_style.dart';

export 'exported_file.dart';

sealed class QrExportFailure extends Failure {
  const QrExportFailure();
}

final class ExportOutOfSpace extends QrExportFailure {
  const ExportOutOfSpace();
}

final class ExportInvalidLogo extends QrExportFailure {
  const ExportInvalidLogo();
}

/// Qualquer outro problema ao criar ou gravar o arquivo.
final class ExportWriteFailed extends QrExportFailure {
  const ExportWriteFailed();
}

abstract interface class QrExporter {
  /// Cria o arquivo com a margem de 4 módulos. [width] é a largura em pixels,
  /// com a margem. Falhas: [QrExportFailure].
  Future<Result<ExportedFile>> export({
    required QrMatrix matrix,
    required QrStyle style,
    required QrExportFormat format,
    required int width,
  });
}
