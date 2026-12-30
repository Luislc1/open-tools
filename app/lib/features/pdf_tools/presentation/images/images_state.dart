import '../../../../core/sharing/file_sharer.dart';
import '../../domain/image_pdf_builder.dart';

/// Uma imagem da lista. Sem [image], ainda está sendo lida.
final class ImageItem {
  const ImageItem({
    required this.id,
    required this.file,
    this.image,
    this.sizeInBytes,
  });

  /// Identifica a linha quando a ordem muda.
  final int id;
  final PickedFile file;
  final PdfImage? image;
  final int? sizeInBytes;

  String get name => file.name;

  ImageItem copyWith({PdfImage? image, int? sizeInBytes}) => ImageItem(
    id: id,
    file: file,
    image: image ?? this.image,
    sizeInBytes: sizeInBytes ?? this.sizeInBytes,
  );
}

/// Uma imagem escolhida que não entrou na lista.
typedef ImageRefusal = ({String name, PdfFailure failure});

sealed class ImagesState {
  const ImagesState();
}

/// Montando a lista. [failure] é da última escolha ou geração.
final class ImagesEditing extends ImagesState {
  const ImagesEditing({
    this.failure,
    this.whileGenerating = false,
    this.gaveUp = false,
  });

  final PdfFailure? failure;

  /// A falha foi ao gerar, e dá para tentar de novo.
  final bool whileGenerating;

  /// A pessoa desistiu de escolher: não há novidade a dizer.
  final bool gaveUp;
}

/// Escolhendo e lendo imagens.
final class ImagesAdding extends ImagesState {
  const ImagesAdding({this.copying, this.slow = false});

  /// A cópia dos arquivos, só depois de 300 ms.
  final PdfProcessing? copying;

  /// A leitura passou de 300 ms.
  final bool slow;
}

/// Gerando o PDF.
final class ImagesRunning extends ImagesState {
  const ImagesRunning({
    this.visible = false,
    this.progress,
    this.cancelling = false,
  });

  /// O andamento só aparece depois de 300 ms, para não piscar.
  final bool visible;
  final PdfProgress? progress;
  final bool cancelling;
}

enum ImagesShare { idle, sharing, done }

/// O PDF está pronto para salvar ou compartilhar.
final class ImagesReady extends ImagesState {
  const ImagesReady({
    required this.output,
    required this.pageCount,
    this.sizeInBytes,
    this.share = ImagesShare.idle,
    this.shareFailure,
  });

  final PdfOutput output;
  final int pageCount;

  /// Sem valor enquanto não é lido.
  final int? sizeInBytes;
  final ImagesShare share;
  final FileShareFailure? shareFailure;

  ImagesReady copyWith({
    int? sizeInBytes,
    ImagesShare? share,
    FileShareFailure? shareFailure,
  }) => ImagesReady(
    output: output,
    pageCount: pageCount,
    sizeInBytes: sizeInBytes ?? this.sizeInBytes,
    share: share ?? this.share,
    shareFailure: shareFailure,
  );
}
