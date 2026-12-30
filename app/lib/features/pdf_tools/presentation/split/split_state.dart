import '../../../../core/sharing/file_sharer.dart';
import '../../domain/pdf_writer.dart';

/// Como dividir: o que o domínio oferece.
enum SplitMode { ranges, everyPage }

/// O arquivo escolhido que não entrou.
typedef SplitRefusal = ({String name, PdfFailure failure});

sealed class SplitState {
  const SplitState();
}

/// Escolhendo o arquivo e o modo. [failure] é da última escolha ou geração.
final class SplitEditing extends SplitState {
  const SplitEditing({this.failure, this.whileGenerating = false});

  final PdfFailure? failure;

  /// A falha foi ao gerar, e dá para tentar de novo.
  final bool whileGenerating;
}

/// Escolhendo e lendo o arquivo.
final class SplitAdding extends SplitState {
  const SplitAdding({this.copying, this.slow = false});

  /// A cópia do arquivo, só depois de 300 ms.
  final PdfProcessing? copying;

  /// A leitura passou de 300 ms.
  final bool slow;
}

/// Gerando os PDFs.
final class SplitRunning extends SplitState {
  const SplitRunning({
    this.visible = false,
    this.progress,
    this.cancelling = false,
  });

  /// O andamento só aparece depois de 300 ms, para não piscar.
  final bool visible;
  final PdfProgress? progress;
  final bool cancelling;
}

enum SplitShare { idle, sharing, done }

/// Os PDFs estão prontos para salvar ou compartilhar.
final class SplitReady extends SplitState {
  const SplitReady({
    required this.outputs,
    this.share = SplitShare.idle,
    this.shareFailure,
  });

  final List<PdfOutput> outputs;
  final SplitShare share;
  final FileShareFailure? shareFailure;

  SplitReady copyWith({SplitShare? share, FileShareFailure? shareFailure}) =>
      SplitReady(
        outputs: outputs,
        share: share ?? this.share,
        shareFailure: shareFailure,
      );
}
