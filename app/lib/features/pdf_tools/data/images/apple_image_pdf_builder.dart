import 'package:flutter/services.dart';

import '../../../../core/result.dart';
import '../../domain/image_pdf_builder.dart';
import '../files/pdf_temporary_files.dart';
import '../reader/pdf.g.dart';

/// [ImagePdfBuilder] com o ImageIO e o CoreGraphics. Nome, caminho e conteúdo
/// não são registrados.
///
/// O lado nativo desenha uma imagem por pedido, e é entre uma e outra que o
/// cancelamento vale e o andamento é avisado. Sem prazo: fotos grandes demoram.
final class AppleImagePdfBuilder implements ImagePdfBuilder {
  AppleImagePdfBuilder({required this._files, PdfImageApi? api})
    : _api = api ?? PdfImageApi();

  /// Sobra exigida no aparelho além do que cada imagem deve ocupar.
  static const spaceMargin = 20 * 1024 * 1024;

  /// Os trabalhos são do lado nativo, que é um só para todas as instâncias.
  static int _jobs = 0;

  final PdfTemporaryFiles _files;
  final PdfImageApi _api;

  @override
  Future<Result<PdfImage>> inspect(PickedFile file) async {
    try {
      final header = await _api.inspect(file.path);
      // Antes de criar a entidade, que não aceita uma imagem grande demais.
      if (header.pixelWidth * header.pixelHeight > PdfImage.maxPixels) {
        return Err(
          PdfUnsupportedImage(file.name, UnsupportedImageReason.tooLarge),
        );
      }
      return Ok(
        PdfImage(
          file: file,
          pixelWidth: header.pixelWidth,
          pixelHeight: header.pixelHeight,
          exifOrientation: header.exifOrientation,
        ),
      );
    } on PlatformException catch (error) {
      return Err(switch (error.code) {
        'unsupported-format' => PdfUnsupportedImage(
          file.name,
          UnsupportedImageReason.unsupportedFormat,
        ),
        'unreadable' => PdfUnsupportedImage(
          file.name,
          UnsupportedImageReason.unreadable,
        ),
        'out-of-memory' => const PdfOutOfMemory(),
        _ => const PdfOperationFailed(),
      });
    } catch (_) {
      return const Err(PdfOperationFailed());
    }
  }

  @override
  Future<Result<PdfOutput>> build(
    List<ImagePageLayout> pages, {
    required String name,
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  }) async {
    if (pages.isEmpty) {
      throw ArgumentError.value(pages, 'pages', 'use uma ou mais');
    }
    bool cancelled() => cancellation?.isCancelled ?? false;
    const Result<PdfOutput> stopped = Err(PdfCancelled());
    void report(PdfProgress progress) {
      if (!cancelled()) onProgress?.call(progress);
    }

    var done = 0;
    void processing() =>
        report(PdfProcessing(completed: done, total: pages.length));

    String? path;
    int? job;
    var delivered = false;
    // A imagem em desenho, para a falha dizer qual foi.
    var drawing = pages.first.image.file;
    try {
      if (cancelled()) return stopped;
      processing();
      path = await _files.newFilePath('pdf');
      if (cancelled()) return stopped;
      final current = job = ++_jobs;
      await _api.begin(current, path);
      for (final page in pages) {
        if (cancelled()) return stopped;
        drawing = page.image.file;
        await _api.addImage(
          current,
          drawing.path,
          PdfImagePlacement(
            pageWidth: page.pageWidth,
            pageHeight: page.pageHeight,
            left: page.left,
            top: page.top,
            width: page.width,
            height: page.height,
            exifOrientation: page.image.exifOrientation,
          ),
          spaceMargin,
        );
        done++;
        processing();
      }
      if (cancelled()) return stopped;
      report(const PdfSaving());
      await _api.finish(current);
      job = null;
      // Um pedido feito durante a gravação final ainda descarta tudo.
      if (cancelled()) return stopped;
      delivered = true;
      return Ok(PdfOutput(path: path, name: pdfFileName(name)));
    } on PlatformException catch (error) {
      if (cancelled()) return stopped;
      return Err(switch (error.code) {
        // A imagem já tinha sido inspecionada: agora ela não abre.
        'unreadable' || 'unsupported-format' => PdfUnsupportedImage(
          drawing.name,
          UnsupportedImageReason.unreadable,
        ),
        'too-large' => PdfUnsupportedImage(
          drawing.name,
          UnsupportedImageReason.tooLarge,
        ),
        'out-of-space' => const PdfOutOfSpace(),
        'out-of-memory' => const PdfOutOfMemory(),
        _ => const PdfOperationFailed(),
      });
    } catch (_) {
      // Inclui a pasta que não pôde ser criada e uma ponte que não responde.
      return cancelled() ? stopped : const Err(PdfOperationFailed());
    } finally {
      if (!delivered) {
        // O trabalho sai antes, para o arquivo não estar mais aberto.
        if (job case final open?) await _discardJob(open);
        if (path case final written?) await _files.discard(written);
      }
    }
  }

  Future<void> _discardJob(int job) async {
    try {
      await _api.discard(job);
    } catch (_) {
      // O resultado já é uma falha; o trabalho sai junto com o app.
    }
  }
}
