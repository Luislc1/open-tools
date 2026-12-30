/// Implementações em memória das interfaces do PDF.
///
/// Cada uma guarda o que recebeu. Defina `failure` para a chamada devolver
/// `Err` e `gate` para segurar a resposta e testar carregamento, toque duplo,
/// cancelamento e `dispose`. As que geram arquivos seguem as regras de
/// `pdf_task.dart`: `gate` segura a preparação e `savingGate`, a gravação final.
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:app/core/result.dart';
import 'package:app/features/pdf_tools/domain/image_pdf_builder.dart';
import 'package:app/features/pdf_tools/domain/pdf_file_picker.dart';
import 'package:app/features/pdf_tools/domain/pdf_reader.dart';
import 'package:app/features/pdf_tools/domain/pdf_writer.dart';

PickedFile fakeFile([String name = 'contrato.pdf']) =>
    PickedFile(path: '/temporario/$name', name: name);

PdfSource fakeSource({
  String name = 'contrato.pdf',
  int pageCount = 5,
  Set<PdfFeature> features = const {},
}) => PdfSource(
  file: fakeFile(name),
  pageCount: pageCount,
  sizeInBytes: 1024,
  features: features,
);

class FakePdfReader implements PdfReader {
  /// Falha por nome de arquivo, para um recusado não afetar os outros.
  final failures = <String, PdfFailure>{};
  Completer<void>? gate;
  int pageCount = 5;
  Set<PdfFeature> features = const {};

  @override
  Future<Result<PdfSource>> read(PickedFile file) async {
    await gate?.future;
    final failure = failures[file.name];
    if (failure != null) return Err(failure);
    if (pageCount > PdfSource.maxPageCount) {
      return const Err(PdfTooManyPages(maxPages: PdfSource.maxPageCount));
    }
    return Ok(
      fakeSource(name: file.name, pageCount: pageCount, features: features),
    );
  }

  @override
  Future<Result<Uint8List>> thumbnail(
    PdfSource source, {
    required int pageNumber,
    required int maxSide,
  }) async {
    RangeError.checkValueInInterval(pageNumber, 1, source.pageCount);
    await gate?.future;
    final failure = failures[source.name];
    return failure != null
        ? Err(failure)
        : Ok(Uint8List.fromList([pageNumber]));
  }
}

/// A parte comum das operações que geram arquivos.
class FakePdfJob {
  PdfFailure? failure;
  Completer<void>? gate;
  Completer<void>? savingGate;

  /// Arquivos gerados e não descartados.
  final files = <String>[];

  Future<Result<List<PdfOutput>>> run(
    List<String> names,
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  ) async {
    bool cancelled() => cancellation?.isCancelled ?? false;
    if (cancelled()) return const Err(PdfCancelled());
    onProgress?.call(const PdfProcessing(completed: 0, total: 1));
    await gate?.future;
    if (cancelled()) return const Err(PdfCancelled());
    final failure = this.failure;
    if (failure != null) return Err(failure);
    onProgress?.call(const PdfProcessing(completed: 1, total: 1));
    onProgress?.call(const PdfSaving());
    await savingGate?.future;
    if (cancelled()) return const Err(PdfCancelled());
    final outputs = [
      for (final name in names)
        PdfOutput(path: '/temporario/$name', name: name),
    ];
    files.addAll(outputs.map((output) => output.path));
    return Ok(outputs);
  }

  Future<Result<PdfOutput>> single(
    String name,
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  ) async => switch (await run([pdfFileName(name)], onProgress, cancellation)) {
    Ok(:final value) => Ok(value.single),
    Err(:final failure) => Err(failure),
  };
}

class FakePdfWriter extends FakePdfJob implements PdfWriter {
  final merged = <List<PdfSource>>[];
  final splits = <SplitPlan>[];
  final organized = <PagePlan>[];

  @override
  Future<Result<PdfOutput>> merge(
    List<PdfSource> sources, {
    required String name,
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  }) {
    if (sources.length < 2) throw ArgumentError.value(sources, 'sources');
    merged.add(List.of(sources));
    return single(name, onProgress, cancellation);
  }

  @override
  Future<Result<List<PdfOutput>>> split(
    PdfSource source,
    SplitPlan plan, {
    required String name,
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  }) {
    splits.add(plan);
    return run(plan.fileNames(name), onProgress, cancellation);
  }

  @override
  Future<Result<PdfOutput>> organize(
    PdfSource source,
    PagePlan plan, {
    required String name,
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  }) {
    organized.add(plan);
    return single(name, onProgress, cancellation);
  }
}

class FakeImagePdfBuilder extends FakePdfJob implements ImagePdfBuilder {
  /// Recusa por nome de arquivo.
  final unsupported = <String, UnsupportedImageReason>{};
  final built = <List<ImagePageLayout>>[];
  int pixelWidth = 400;
  int pixelHeight = 300;

  @override
  Future<Result<PdfImage>> inspect(PickedFile file) async {
    await gate?.future;
    final failure = this.failure;
    if (failure != null) return Err(failure);
    final reason = pixelWidth * pixelHeight > PdfImage.maxPixels
        ? UnsupportedImageReason.tooLarge
        : unsupported[file.name];
    if (reason != null) return Err(PdfUnsupportedImage(file.name, reason));
    return Ok(
      PdfImage(file: file, pixelWidth: pixelWidth, pixelHeight: pixelHeight),
    );
  }

  @override
  Future<Result<PdfOutput>> build(
    List<ImagePageLayout> pages, {
    required String name,
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  }) {
    if (pages.isEmpty) throw ArgumentError.value(pages, 'pages');
    built.add(List.of(pages));
    return single(name, onProgress, cancellation);
  }
}

class FakePdfFilePicker implements PdfFilePicker {
  /// O que a pessoa "escolhe". Vazia é desistir.
  List<PickedFile> picked = [fakeFile()];
  PdfFailure? failure;
  Completer<void>? gate;
  final origins = <ImageOrigin>[];
  final discarded = <String>[];

  Future<Result<List<PickedFile>>> _pick(PdfCancellation? cancellation) async {
    await gate?.future;
    if (cancellation?.isCancelled ?? false) return const Err(PdfCancelled());
    final failure = this.failure;
    return failure != null ? Err(failure) : Ok(List.unmodifiable(picked));
  }

  @override
  Future<Result<List<PickedFile>>> pickPdfs({
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  }) => _pick(cancellation);

  @override
  Future<Result<List<PickedFile>>> pickImages(
    ImageOrigin origin, {
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  }) {
    origins.add(origin);
    return _pick(cancellation);
  }

  @override
  Future<void> discard(List<PickedFile> files) async =>
      discarded.addAll(files.map((file) => file.path));
}
