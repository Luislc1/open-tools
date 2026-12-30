import '../../../../core/sharing/file_sharer.dart';
import '../../domain/pdf_writer.dart';

/// O arquivo escolhido que não entrou.
typedef OrganizeRefusal = ({String name, PdfFailure failure});

sealed class OrganizeState {
  const OrganizeState();
}

/// Mexendo nas páginas. [failure] é da última escolha ou geração.
final class OrganizeEditing extends OrganizeState {
  const OrganizeEditing({this.failure, this.whileGenerating = false});

  final PdfFailure? failure;

  /// A falha foi ao gerar, e dá para tentar de novo.
  final bool whileGenerating;
}

/// Escolhendo e lendo o arquivo.
final class OrganizeAdding extends OrganizeState {
  const OrganizeAdding({this.copying, this.slow = false});

  /// A cópia do arquivo, só depois de 300 ms.
  final PdfProcessing? copying;

  /// A leitura passou de 300 ms.
  final bool slow;
}

/// Gerando o PDF.
final class OrganizeRunning extends OrganizeState {
  const OrganizeRunning({
    this.visible = false,
    this.progress,
    this.cancelling = false,
  });

  /// O andamento só aparece depois de 300 ms, para não piscar.
  final bool visible;
  final PdfProgress? progress;
  final bool cancelling;
}

enum OrganizeShare { idle, sharing, done }

/// O PDF está pronto para salvar ou compartilhar.
final class OrganizeReady extends OrganizeState {
  const OrganizeReady({
    required this.output,
    required this.pageCount,
    required this.extracted,
    this.sizeInBytes,
    this.share = OrganizeShare.idle,
    this.shareFailure,
  });

  final PdfOutput output;
  final int pageCount;

  /// Só com as páginas escolhidas.
  final bool extracted;

  /// Sem valor, ainda não foi medido, ou não deu para medir.
  final int? sizeInBytes;
  final OrganizeShare share;
  final FileShareFailure? shareFailure;

  OrganizeReady copyWith({
    int? sizeInBytes,
    OrganizeShare? share,
    FileShareFailure? shareFailure,
  }) => OrganizeReady(
    output: output,
    pageCount: pageCount,
    extracted: extracted,
    sizeInBytes: sizeInBytes ?? this.sizeInBytes,
    share: share ?? this.share,
    shareFailure: shareFailure,
  );
}
