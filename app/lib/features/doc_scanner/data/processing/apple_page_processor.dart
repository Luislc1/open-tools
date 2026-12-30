import 'dart:async';

import 'package:flutter/services.dart';

import '../../../../core/files/temporary_files.dart';
import '../../../../core/result.dart';
import '../../domain/page_processor.dart';
import '../scanner.g.dart';
import 'detected_corners.dart';
import 'scan_bridge.dart';

/// [PageProcessor] com o ImageIO, o Vision e o Core Image. Caminho e conteúdo
/// não são registrados.
final class ApplePageProcessor implements PageProcessor {
  /// [_files] é a pasta de `scanTemporaryFiles`, a mesma da câmera.
  ApplePageProcessor({required this._files, ScanPageApi? api})
    : _api = api ?? ScanPageApi();

  /// Os pedidos são do lado nativo, que é um só para todas as instâncias.
  static int _requests = 0;

  final TemporaryFiles _files;
  final ScanPageApi _api;

  @override
  Future<Result<ScanImageSize>> inspect(String path) async {
    try {
      final header = await _api.inspect(path);
      final PageHeader(:width, :height) = header;
      if (width < 1 || height < 1) {
        return const Err(ScanImageRejected(ScanImageProblem.unreadable));
      }
      // Antes de criar o tamanho, que não aceita uma imagem grande demais. Por
      // divisão: o produto de dois lados enormes estoura o `int`.
      if (width > ScanImageSize.maxPixels ~/ height) {
        return const Err(ScanImageRejected(ScanImageProblem.tooLarge));
      }
      return Ok(ScanImageSize(width: width, height: height));
    } on PlatformException catch (error) {
      return Err(scanFailureOf(error.code));
    } catch (_) {
      return const Err(ScanOperationFailed());
    }
  }

  @override
  Future<Result<ScanCorners>> detectCorners(
    String path, {
    ScanCancellation? cancellation,
  }) => _ask(
    cancellation,
    (request) async => detectedCorners(await _api.detectCorners(request, path)),
  );

  @override
  Future<Result<Uint8List>> preview(
    ScanPage page, {
    required int maxSide,
    ScanCancellation? cancellation,
  }) {
    PageProcessor.checkPreviewSide(maxSide);
    return _ask(
      cancellation,
      (request) => _api.preview(request, pageRecipe(page), maxSide),
    );
  }

  @override
  Future<void> discard(List<String> paths) async {
    for (final path in paths) {
      try {
        if (await _files.contains(path)) await _files.discard(path);
      } catch (_) {
        // O que sobrar sai na próxima abertura.
      }
    }
  }

  /// Um pedido que [cancellation] interrompe no lado nativo.
  Future<Result<T>> _ask<T>(
    ScanCancellation? cancellation,
    Future<T> Function(int request) ask,
  ) async {
    bool cancelled() => cancellation?.isCancelled ?? false;
    if (cancelled()) return const Err(ScanCancelled());
    final request = ++_requests;
    var answered = false;
    unawaited(
      cancellation?.whenCancelled.then((_) async {
        if (answered) return;
        try {
          await _api.cancel(request);
        } catch (_) {
          // O resultado já é descartado aqui.
        }
      }),
    );
    try {
      final value = await ask(request);
      if (cancelled()) return const Err(ScanCancelled());
      return Ok(value);
    } on PlatformException catch (error) {
      return Err(
        cancelled() ? const ScanCancelled() : scanFailureOf(error.code),
      );
    } catch (_) {
      return Err(
        cancelled() ? const ScanCancelled() : const ScanOperationFailed(),
      );
    } finally {
      answered = true;
    }
  }
}
