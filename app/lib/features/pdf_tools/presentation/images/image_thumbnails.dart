import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

import '../../domain/image_pdf_builder.dart';
import 'image_files.dart';

/// As miniaturas da lista, pedidas só para as linhas à vista.
///
/// Guarda no máximo [capacity] delas, ou quantas estiverem à vista, se forem
/// mais. Uma é decodificada por vez, porque abrir uma foto grande pesa.
class ImageThumbnails {
  ImageThumbnails(this._load, {this.capacity = 60});

  /// O maior lado, em pixels.
  static const maxSide = 176;

  final ThumbnailLoader _load;
  final int capacity;

  /// Da menos para a mais usada.
  final _cache = <int, ui.Image>{};
  final _shown = <int, ({ValueNotifier<ui.Image?> notifier, int count})>{};

  /// A última a aparecer é a primeira a ser desenhada.
  final _queue = <int, PdfImage>{};

  /// As que saíram da lista: o que chegar depois é descartado.
  final _forgotten = <int>{};
  int? _loading;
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
    if (thumbnail == null && _loading != id) {
      _queue[id] = image;
      // Depois da montagem, para nada mudar no meio do desenho.
      scheduleMicrotask(_next);
    }
    return notifier;
  }

  /// A linha saiu da tela. Se ainda não foi desenhada, deixa de ser pedida.
  void hide(int id) {
    final entry = _shown[id];
    if (entry == null) return;
    if (entry.count > 1) {
      _shown[id] = (notifier: entry.notifier, count: entry.count - 1);
      return;
    }
    _shown.remove(id);
    _queue.remove(id);
  }

  /// A imagem saiu da lista.
  void forget(int id) {
    _forgotten.add(id);
    _queue.remove(id);
    _shown[id]?.notifier.value = null;
    _cache.remove(id)?.dispose();
  }

  void _next() {
    if (_disposed || _loading != null || _queue.isEmpty) return;
    final id = _queue.keys.last;
    unawaited(_decode(id, _queue.remove(id)!));
  }

  Future<void> _decode(int id, PdfImage image) async {
    _loading = id;
    ui.Image? thumbnail;
    try {
      thumbnail = await _load(image, maxSide);
    } finally {
      _loading = null;
    }
    if (_disposed || _forgotten.contains(id)) {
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
    for (final thumbnail in _cache.values) {
      thumbnail.dispose();
    }
    _cache.clear();
  }
}
