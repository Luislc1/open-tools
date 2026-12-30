import '../../../../core/sharing/file_sharer.dart';
import '../../domain/scan_export.dart';

/// Uma foto que não entrou: a posição dela entre as pedidas e o motivo. Sem
/// [problem], ela não abriu por outra falha, em [failure].
typedef ScanRefusal = ({
  int number,
  ScanImageProblem? problem,
  ScanFailure failure,
});

/// O que aconteceu na última entrada ou exclusão, para a tela avisar.
final class ReviewNotice {
  const ReviewNotice({
    this.added = 0,
    this.filtered = false,
    this.leftOut = 0,
    this.deleted,
    this.failure,
  });

  /// Páginas novas no fim, quando já havia outras.
  final int added;

  /// Todas as novas entraram com o filtro inicial.
  final bool filtered;

  /// Fotos que passaram do limite de páginas.
  final int leftOut;

  /// O número da página excluída.
  final int? deleted;

  /// Falha da câmera, das fotos ou do ajuste dos cantos.
  final ScanFailure? failure;

  bool get isEmpty =>
      added == 0 && leftOut == 0 && deleted == null && failure == null;
}

/// Como terminou um pedido de páginas novas.
enum AddOutcome {
  /// Ignorado: já havia um pedido em andamento, ou a tela saiu.
  ignored,
  added,

  /// Nada chegou: a pessoa desistiu.
  gaveUp,

  /// Sem câmera ou sem permissão.
  cameraProblem,

  /// Falhou, ou nenhuma foto entrou.
  failed,
}

sealed class ExportState {
  const ExportState();
}

/// Escolhendo o formato. [failure] é da última tentativa.
final class ExportIdle extends ExportState {
  const ExportIdle({this.failure});

  final ScanFailure? failure;
}

final class ExportRunning extends ExportState {
  const ExportRunning({
    this.visible = false,
    this.progress,
    this.cancelling = false,
  });

  /// O andamento só aparece depois de 300 ms, para não piscar.
  final bool visible;
  final ScanProgress? progress;
  final bool cancelling;
}

enum ShareStage { idle, sharing, done }

final class ExportReady extends ExportState {
  const ExportReady({
    required this.outputs,
    required this.format,
    this.sizeInBytes,
    this.share = ShareStage.idle,
    this.shareFailure,
  });

  final List<ScanOutput> outputs;
  final ScanFormat format;

  /// Soma dos arquivos. Sem valor enquanto não é lido.
  final int? sizeInBytes;
  final ShareStage share;
  final FileShareFailure? shareFailure;

  ExportReady copyWith({
    int? sizeInBytes,
    ShareStage? share,
    FileShareFailure? shareFailure,
  }) => ExportReady(
    outputs: outputs,
    format: format,
    sizeInBytes: sizeInBytes ?? this.sizeInBytes,
    share: share ?? this.share,
    shareFailure: shareFailure,
  );
}
