import 'dart:typed_data';

import '../../../../core/sharing/file_sharer.dart';
import '../../domain/pdf_writer.dart';

/// Um arquivo da lista. Sem [source], ainda está sendo lido.
final class MergeItem {
  const MergeItem({
    required this.id,
    required this.file,
    this.source,
    this.thumbnail,
  });

  /// Identifica a linha quando a ordem muda.
  final int id;
  final PickedFile file;
  final PdfSource? source;

  /// PNG da primeira página.
  final Uint8List? thumbnail;

  String get name => file.name;

  MergeItem copyWith({PdfSource? source, Uint8List? thumbnail}) => MergeItem(
    id: id,
    file: file,
    source: source ?? this.source,
    thumbnail: thumbnail ?? this.thumbnail,
  );
}

/// Um arquivo escolhido que não entrou na lista.
typedef MergeRefusal = ({String name, PdfFailure failure});

sealed class MergeState {
  const MergeState();
}

/// Montando a lista. [failure] é da última escolha ou geração.
final class MergeEditing extends MergeState {
  const MergeEditing({this.failure, this.whileGenerating = false});

  final PdfFailure? failure;

  /// A falha foi ao gerar, e dá para tentar de novo.
  final bool whileGenerating;
}

/// Escolhendo e lendo arquivos.
final class MergeAdding extends MergeState {
  const MergeAdding({this.copying, this.slow = false});

  /// A cópia dos arquivos, só depois de 300 ms.
  final PdfProcessing? copying;

  /// A leitura passou de 300 ms.
  final bool slow;
}

/// Gerando o PDF.
final class MergeRunning extends MergeState {
  const MergeRunning({
    this.visible = false,
    this.progress,
    this.cancelling = false,
  });

  /// O andamento só aparece depois de 300 ms, para não piscar.
  final bool visible;
  final PdfProgress? progress;
  final bool cancelling;
}

enum MergeShare { idle, sharing, done }

/// O PDF está pronto para salvar ou compartilhar.
final class MergeReady extends MergeState {
  const MergeReady({
    required this.output,
    required this.pageCount,
    this.sizeInBytes,
    this.share = MergeShare.idle,
    this.shareFailure,
  });

  final PdfOutput output;
  final int pageCount;

  /// Sem valor enquanto não é lido.
  final int? sizeInBytes;
  final MergeShare share;
  final FileShareFailure? shareFailure;

  MergeReady copyWith({
    int? sizeInBytes,
    MergeShare? share,
    FileShareFailure? shareFailure,
  }) => MergeReady(
    output: output,
    pageCount: pageCount,
    sizeInBytes: sizeInBytes ?? this.sizeInBytes,
    share: share ?? this.share,
    shareFailure: shareFailure,
  );
}
