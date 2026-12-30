import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';

import '../../../../core/result.dart';
import '../../domain/image_thumbnailer.dart';
import '../reader/pdf.g.dart';

/// [ImageThumbnailer] com o ImageIO. Nome, caminho e conteúdo não são
/// registrados.
final class AppleImageThumbnailer implements ImageThumbnailer {
  AppleImageThumbnailer({PdfImageApi? api}) : _api = api ?? PdfImageApi();

  /// Maior lado de uma miniatura, em pixels. Pedidos maiores são reduzidos a
  /// este valor, para não gastar memória demais.
  static const maxThumbnailSide = 2048;

  /// Os pedidos são do lado nativo, que é um só para todas as instâncias.
  static int _requests = 0;

  final PdfImageApi _api;

  @override
  Future<Result<Uint8List>> thumbnail(
    PdfImage image, {
    required int maxSide,
    PdfCancellation? cancellation,
  }) async {
    if (maxSide < 1) throw RangeError.range(maxSide, 1, null, 'maxSide');
    bool cancelled() => cancellation?.isCancelled ?? false;
    const Result<Uint8List> stopped = Err(PdfCancelled());
    if (cancelled()) return stopped;

    final request = ++_requests;
    var answered = false;
    unawaited(
      cancellation?.whenCancelled.then((_) async {
        if (!answered) await _cancel(request);
      }),
    );
    try {
      final bytes = await _api.thumbnail(
        request,
        image.file.path,
        min(maxSide, maxThumbnailSide),
      );
      return cancelled() ? stopped : Ok(bytes);
    } on PlatformException catch (error) {
      if (cancelled()) return stopped;
      final name = image.file.name;
      return Err(switch (error.code) {
        'unreadable' => PdfUnsupportedImage(
          name,
          UnsupportedImageReason.unreadable,
        ),
        'unsupported-format' => PdfUnsupportedImage(
          name,
          UnsupportedImageReason.unsupportedFormat,
        ),
        'too-large' => PdfUnsupportedImage(
          name,
          UnsupportedImageReason.tooLarge,
        ),
        'out-of-memory' => const PdfOutOfMemory(),
        _ => const PdfOperationFailed(),
      });
    } catch (_) {
      return cancelled() ? stopped : const Err(PdfOperationFailed());
    } finally {
      answered = true;
    }
  }

  Future<void> _cancel(int request) async {
    try {
      await _api.cancelThumbnail(request);
    } catch (_) {
      // A resposta do pedido já é descartada.
    }
  }
}
