import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

import '../../../../core/result.dart';
import '../../domain/image_thumbnailer.dart';
import 'image_files.dart';

/// As miniaturas da lista, pedidas só para as linhas à vista.
///
/// Guarda no máximo [capacity] delas, ou quantas estiverem à vista, se forem
/// mais. O pedido de uma linha que sai da tela é cancelado.
class ImageThumbnails {
  ImageThumbnails(
    this._thumbnailer, {
    this._decode = decodeThumbnail,
    this.capacity = 60,
  });

  /// O maior lado, em pixels.
  static const maxSide = 176;

  /// Quantas são pedidas ao mesmo tempo.
  static const concurrency = 2;

  final ImageThumbnailer _thumbnailer;
  final ThumbnailDecoder _decode;
  final int capacity;

  /// Da menos para a mais usada.
  final _cache = <int, ui.Image>{};
  final _shown = <int, ({ValueNotifier<ui.Image?> notifier, int count})>{};

  /// A última a aparecer é a primeira a ser desenhada.
  final _queue = <int, PdfImage>{};

  /// Os pedidos que ainda valem. O que é cancelado sai na hora, mas ocupa a
  /// vaga em [_running] até responder.
  final _loading = <int, PdfCancellation>{};
  int _running = 0;
  bool _disposed = false;

  /// Quantas estão guardadas.
  @visibleForTesting
  int get cached => _cache.length;

  /// A linha apareceu. Para cada chamada, uma de [hide].
  ValueListenable<ui.Image?> show(int id, PdfImage image) {
    final entry = _shown[id];
    if (entry != null) {
      _shown[id] = (notifier: entry.notifier, count: entry.count + 1);
      return entry.notifier;
    }
    final thumbnail = _cache.remove(id);
    if (thumbnail != null) _cache[id] = thumbnail;
    final notifier = ValueNotifier(thumbnail);
    _shown[id] = (notifier: notifier, count: 1);
    if (thumbnail == null && !_loading.containsKey(id)) {
      _queue[id] = image;
      // Depois da montagem, para nada mudar no meio do desenho.
      scheduleMicrotask(_next);
    }
    return notifier;
  }

  /// A linha saiu da tela. O que ainda não chegou deixa de ser pedido.
  void hide(int id) {
    final entry = _shown[id];
    if (entry == null) return;
    if (entry.count > 1) {
      _shown[id] = (notifier: entry.notifier, count: entry.count - 1);
      return;
    }
    _shown.remove(id);
    _drop(id);
  }

  /// A imagem saiu da lista.
  void forget(int id) {
    _drop(id);
    _shown[id]?.notifier.value = null;
    _cache.remove(id)?.dispose();
  }

  void _drop(int id) {
    _queue.remove(id);
    _loading.remove(id)?.cancel();
  }

  void _next() {
    while (!_disposed && _running < concurrency && _queue.isNotEmpty) {
      final id = _queue.keys.last;
      unawaited(_load(id, _queue.remove(id)!));
    }
  }

  Future<void> _load(int id, PdfImage image) async {
    final cancellation = _loading[id] = PdfCancellation();
    _running++;
    ui.Image? thumbnail;
    try {
      final result = await _thumbnailer.thumbnail(
        image,
        maxSide: maxSide,
        cancellation: cancellation,
      );
      if (result case Ok(:final value) when !cancellation.isCancelled) {
        thumbnail = await _decode(value);
      }
    } finally {
      _running--;
      if (_loading[id] == cancellation) _loading.remove(id);
    }
    if (cancellation.isCancelled) {
      thumbnail?.dispose();
    } else if (thumbnail != null) {
      // Sem miniatura, fica o ícone, até a linha aparecer de novo.
      _cache[id] = thumbnail;
      _shown[id]?.notifier.value = thumbnail;
      _trim();
    }
    _next();
  }

  void _trim() {
    for (final id in _cache.keys.toList()) {
      if (_cache.length <= capacity) return;
      if (!_shown.containsKey(id)) _cache.remove(id)!.dispose();
    }
  }

  void dispose() {
    _disposed = true;
    _queue.clear();
    for (final cancellation in _loading.values) {
      cancellation.cancel();
    }
    _loading.clear();
    for (final thumbnail in _cache.values) {
      thumbnail.dispose();
    }
    _cache.clear();
  }
}
