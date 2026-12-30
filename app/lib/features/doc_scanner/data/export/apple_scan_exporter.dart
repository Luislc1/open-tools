import 'dart:io';

import 'package:flutter/services.dart';

import '../../../../core/files/temporary_files.dart';
import '../../../../core/result.dart';
import '../../domain/scan_export.dart';
import '../processing/scan_bridge.dart';
import '../scanner.g.dart';
import 'scan_page_layout.dart';

/// [ScanExporter] com o Core Image e o gerador de imagens para PDF. Caminho,
/// nome e conteúdo não são registrados.
///
/// O lado nativo gera uma página por pedido, e é entre uma e outra que o
/// cancelamento vale e o andamento é avisado. Sem prazo: fotos grandes demoram.
final class AppleScanExporter implements ScanExporter {
  /// [_files] é a pasta de `scanTemporaryFiles`, a mesma da câmera.
  AppleScanExporter({required this._files, ScanExportApi? api})
    : _api = api ?? ScanExportApi();

  /// Sobra exigida no aparelho além do que cada página deve ocupar.
  static const spaceMargin = 20 * 1024 * 1024;

  /// "Sem espaço no dispositivo", no iOS, no macOS e no Linux.
  static const _noSpaceLeft = 28;

  /// Os trabalhos são do lado nativo, que é um só para todas as instâncias.
  static int _jobs = 0;

  final TemporaryFiles _files;
  final ScanExportApi _api;

  @override
  Future<Result<List<ScanOutput>>> export(
    ScanExportRequest request, {
    ScanProgressListener? onProgress,
    ScanCancellation? cancellation,
  }) async {
    bool cancelled() => cancellation?.isCancelled ?? false;
    const Result<List<ScanOutput>> stopped = Err(ScanCancelled());
    void report(ScanProgress progress) {
      if (!cancelled()) onProgress?.call(progress);
    }

    final total = request.pages.length;
    final pdf = request.format == ScanFormat.pdf;
    int? job;
    var written = const <String>[];
    var delivered = false;
    // A página em andamento, para a falha dizer qual foi.
    int? pageNumber;
    try {
      if (cancelled()) return stopped;
      report(ScanProcessing(completed: 0, total: total));
      // O Swift grava direto na pasta, que precisa existir.
      final folder = File(await _files.newFilePath('')).parent.path;
      if (cancelled()) return stopped;
      final current = job = ++_jobs;
      await _api.begin(current, folder, _files.prefix, pdf);
      for (final (index, page) in request.pages.indexed) {
        if (cancelled()) return stopped;
        pageNumber = index + 1;
        final rendered = await _api.renderPage(
          current,
          pageRecipe(page),
          spaceMargin,
        );
        if (pdf) {
          if (cancelled()) return stopped;
          await _api.addToPdf(
            current,
            scanPagePlacement(
              rendered.width,
              rendered.height,
              request.pageSize,
            ),
            spaceMargin,
          );
        }
        report(ScanProcessing(completed: index + 1, total: total));
      }
      pageNumber = null;
      if (cancelled()) return stopped;
      report(const ScanSaving());
      written = await _api.finish(current);
      job = null;
      // Um pedido feito durante a gravação final ainda descarta tudo.
      if (cancelled()) return stopped;
      if (written.length != request.fileNames.length) {
        return const Err(ScanOperationFailed());
      }
      delivered = true;
      return Ok(
        List.unmodifiable([
          for (final (index, name) in request.fileNames.indexed)
            ScanOutput(path: written[index], name: name),
        ]),
      );
    } on PlatformException catch (error) {
      if (cancelled()) return stopped;
      return Err(scanFailureOf(error.code, pageNumber: pageNumber));
    } on FileSystemException catch (error) {
      if (cancelled()) return stopped;
      return Err(
        error.osError?.errorCode == _noSpaceLeft
            ? const ScanOutOfSpace()
            : const ScanOperationFailed(),
      );
    } catch (_) {
      // Inclui uma ponte que não responde.
      return cancelled() ? stopped : const Err(ScanOperationFailed());
    } finally {
      if (!delivered) {
        if (job case final open?) await _discardJob(open);
        for (final path in written) {
          await _files.discard(path);
        }
      }
    }
  }

  Future<void> _discardJob(int job) async {
    try {
      await _api.discard(job);
    } catch (_) {
      // O resultado já é uma falha; o que sobrar sai na próxima abertura.
    }
  }
}
