import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../../../../core/result.dart';
import '../../domain/pdf_reader.dart';

/// As miniaturas de um arquivo, pedidas só para as páginas à vista.
///
/// Guarda no máximo [capacity] delas, ou quantas estiverem à vista, se forem
/// mais. A que sai também sai do cache de imagens.
class PageThumbnails {
  PageThumbnails(this._reader, this._source, {this.capacity = 60});

  /// O maior lado, em pixels.
  static const maxSide = 360;

  /// Quantas são desenhadas ao mesmo tempo.
  static const concurrency = 2;

  final PdfReader _reader;
  final PdfSource _source;
  final int capacity;

  /// Da menos para a mais usada.
  final _cache = <int, Uint8List>{};
  final _shown = <int, ({ValueNotifier<Uint8List?> notifier, int count})>{};

  /// A última a aparecer é a primeira a ser desenhada.
  final _queue = <int>[];
  final _loading = <int>{};
  bool _disposed = false;

  /// Quantas estão guardadas.
  @visibleForTesting
  int get cached => _cache.length;

  /// A página apareceu. Para cada chamada, uma de [hide].
  ValueListenable<Uint8List?> show(int page) {
    final entry = _shown[page];
    if (entry != null) {
      _shown[page] = (notifier: entry.notifier, count: entry.count + 1);
      return entry.notifier;
    }
    final bytes = _cache.remove(page);
    if (bytes != null) _cache[page] = bytes;
    final notifier = ValueNotifier(bytes);
    _shown[page] = (notifier: notifier, count: 1);
    if (bytes == null && !_loading.contains(page)) {
      _queue.add(page);
      // Depois da montagem, para nada mudar no meio do desenho.
      scheduleMicrotask(_next);
    }
    return notifier;
  }

  /// A página saiu da tela. Se ainda não foi desenhada, deixa de ser pedida.
  void hide(int page) {
    final entry = _shown[page];
    if (entry == null) return;
    if (entry.count > 1) {
      _shown[page] = (notifier: entry.notifier, count: entry.count - 1);
      return;
    }
    _shown.remove(page);
    _queue.remove(page);
  }

  void _next() {
    while (!_disposed && _loading.length < concurrency && _queue.isNotEmpty) {
      unawaited(_load(_queue.removeLast()));
    }
  }

  Future<void> _load(int page) async {
    _loading.add(page);
    Result<Uint8List>? result;
    try {
      result = await _reader.thumbnail(
        _source,
        pageNumber: page,
        maxSide: maxSide,
      );
    } finally {
      _loading.remove(page);
    }
    if (_disposed) return;
    // Sem miniatura, fica o ícone, até a página aparecer de novo.
    if (result case Ok(:final value)) {
      _cache[page] = value;
      _shown[page]?.notifier.value = value;
      _trim();
    }
    _next();
  }

  void _trim() {
    if (_cache.length <= capacity) return;
    for (final page in _cache.keys.toList()) {
      if (_cache.length <= capacity) return;
      if (!_shown.containsKey(page)) _evict(_cache.remove(page)!);
    }
  }

  /// A página decodificada não fica na memória.
  void _evict(Uint8List bytes) =>
      PaintingBinding.instance.imageCache.evict(MemoryImage(bytes));

  void dispose() {
    _disposed = true;
    _queue.clear();
    _cache.values.forEach(_evict);
    _cache.clear();
  }
}
