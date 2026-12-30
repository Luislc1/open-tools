/// Implementações em memória das interfaces do digitalizador.
///
/// Cada uma guarda o que recebeu. Defina `failure` para a chamada devolver
/// `Err` e `gate` para segurar a resposta e testar carregamento, toque duplo,
/// cancelamento e `dispose`. O exportador segue as regras de `scan_task.dart`:
/// `gate` segura a preparação e `savingGate`, a gravação final.
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:app/core/result.dart';
import 'package:app/features/doc_scanner/domain/document_camera.dart';
import 'package:app/features/doc_scanner/domain/page_processor.dart';
import 'package:app/features/doc_scanner/domain/scan_export.dart';

class FakeDocumentCamera implements DocumentCamera {
  /// O que a pessoa "fotografa". Vazia é desistir.
  List<String> paths = ['/temporario/pagina-1.jpg'];
  ScanFailure? failure;
  Completer<void>? gate;

  @override
  Future<Result<List<String>>> scan() async {
    await gate?.future;
    final failure = this.failure;
    return failure != null ? Err(failure) : Ok(List.unmodifiable(paths));
  }
}

class FakePageProcessor implements PageProcessor {
  /// Falha por caminho, para uma foto recusada não afetar as outras.
  final failures = <String, ScanFailure>{};
  Completer<void>? gate;
  ScanCorners corners = ScanCorners.full;
  final previewed = <ScanPage>[];
  final discarded = <String>[];

  Future<Result<T>> _answer<T>(
    String path,
    T value, [
    ScanCancellation? cancellation,
  ]) async {
    await gate?.future;
    if (cancellation?.isCancelled ?? false) return const Err(ScanCancelled());
    final failure = failures[path];
    return failure != null ? Err(failure) : Ok(value);
  }

  @override
  Future<Result<ScanImageSize>> inspect(String path) =>
      _answer(path, ScanImageSize(width: 1200, height: 1600));

  @override
  Future<Result<ScanCorners>> detectCorners(
    String path, {
    ScanCancellation? cancellation,
  }) => _answer(path, corners, cancellation);

  @override
  Future<Result<Uint8List>> preview(
    ScanPage page, {
    required int maxSide,
    ScanCancellation? cancellation,
  }) {
    RangeError.checkNotNegative(maxSide - 1, 'maxSide');
    previewed.add(page);
    return _answer(page.path, Uint8List.fromList([page.id]), cancellation);
  }

  @override
  Future<void> discard(List<String> paths) async => discarded.addAll(paths);
}

class FakeScanExporter implements ScanExporter {
  ScanFailure? failure;
  Completer<void>? gate;
  Completer<void>? savingGate;
  final requests = <ScanExportRequest>[];

  /// Arquivos gerados e não descartados.
  final files = <String>[];

  @override
  Future<Result<List<ScanOutput>>> export(
    ScanExportRequest request, {
    ScanProgressListener? onProgress,
    ScanCancellation? cancellation,
  }) async {
    requests.add(request);
    bool cancelled() => cancellation?.isCancelled ?? false;
    final total = request.pages.length;
    if (cancelled()) return const Err(ScanCancelled());
    onProgress?.call(ScanProcessing(completed: 0, total: total));
    await gate?.future;
    if (cancelled()) return const Err(ScanCancelled());
    final failure = this.failure;
    if (failure != null) return Err(failure);
    onProgress?.call(ScanProcessing(completed: total, total: total));
    onProgress?.call(const ScanSaving());
    await savingGate?.future;
    if (cancelled()) return const Err(ScanCancelled());
    final outputs = [
      for (final name in request.fileNames)
        ScanOutput(path: '/temporario/$name', name: name),
    ];
    files.addAll(outputs.map((output) => output.path));
    return Ok(outputs);
  }
}
