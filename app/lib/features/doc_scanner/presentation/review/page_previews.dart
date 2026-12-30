import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../../../../core/result.dart';
import '../../domain/page_processor.dart';

/// O que muda o desenho de uma prévia. O giro fica de fora: quem gira é a tela,
/// sem pedir a imagem de novo.
typedef PreviewKey = ({
  int id,
  ScanCorners corners,
  ScanFilter filter,
  int side,
});

/// As prévias das páginas, só em memória e pedidas enquanto estão à vista.
///
/// As que saem do limite de [capacity] bytes saem também do cache de imagens.
class PagePreviews {
  PagePreviews(this._processor, {this.capacity = 24 * 1000 * 1000});

  /// Na grade, nos filtros e na prévia grande.
  static const thumbnailSide = 400;
  static const chipSide = 200;
  static const largeSide = 1200;

  /// Quantas são desenhadas ao mesmo tempo.
  static const concurrency = 2;

  final PageProcessor _processor;
  final int capacity;

  /// Da menos para a mais usada.
  final _cache = <PreviewKey, Uint8List>{};
  final _shown =
      <
        PreviewKey,
        ({ValueNotifier<Result<Uint8List>?> notifier, ScanPage page, int count})
      >{};

  /// A última a aparecer é a primeira a ser desenhada.
  final _queue = <PreviewKey>[];
  final _loading = <PreviewKey, ScanCancellation>{};
  var _bytes = 0;
  bool _disposed = false;

  static PreviewKey keyOf(ScanPage page, int side) =>
      (id: page.id, corners: page.corners, filter: page.filter, side: side);

  /// A prévia apareceu. Para cada chamada, uma de [hide]. Sem valor, está
  /// carregando.
  ValueListenable<Result<Uint8List>?> show(ScanPage page, int side) {
    final key = keyOf(page, side);
    final entry = _shown[key];
    if (entry != null) {
      _shown[key] = (
        notifier: entry.notifier,
        page: entry.page,
        count: entry.count + 1,
      );
      return entry.notifier;
    }
    final bytes = _cache.remove(key);
    if (bytes != null) _cache[key] = bytes;
    final notifier = ValueNotifier<Result<Uint8List>?>(
      bytes == null ? null : Ok(bytes),
    );
    final upright = ScanPage(
      id: page.id,
      path: page.path,
      corners: page.corners,
      automaticCorners: page.automaticCorners,
      filter: page.filter,
    );
    _shown[key] = (notifier: notifier, page: upright, count: 1);
    if (bytes == null) _enqueue(key);
    return notifier;
  }

  /// A prévia saiu da tela: o pedido dela é cancelado.
  void hide(PreviewKey key) {
    final entry = _shown[key];
    if (entry == null) return;
    if (entry.count > 1) {
      _shown[key] = (
        notifier: entry.notifier,
        page: entry.page,
        count: entry.count - 1,
      );
      return;
    }
    _shown.remove(key);
    _queue.remove(key);
    _loading.remove(key)?.cancel();
    _trim();
  }

  /// Pede de novo uma prévia que falhou.
  void retry(PreviewKey key) {
    final entry = _shown[key];
    if (entry == null || entry.notifier.value is! Err) return;
    entry.notifier.value = null;
    _enqueue(key);
  }

  void _enqueue(PreviewKey key) {
    _queue.add(key);
    // Depois da montagem, para nada mudar no meio do desenho.
    scheduleMicrotask(_next);
  }

  void _next() {
    while (!_disposed && _loading.length < concurrency && _queue.isNotEmpty) {
      unawaited(_load(_queue.removeLast()));
    }
  }

  Future<void> _load(PreviewKey key) async {
    final page = _shown[key]?.page;
    if (page == null) return;
    final cancellation = _loading[key] = ScanCancellation();
    final result = await _processor.preview(
      page,
      maxSide: key.side,
      cancellation: cancellation,
    );
    // Cancelada ou substituída: a resposta é velha.
    if (_disposed || _loading[key] != cancellation) return _next();
    _loading.remove(key);
    if (result case Ok(:final value)) {
      _cache[key] = value;
      _bytes += value.length;
    }
    _shown[key]?.notifier.value = result;
    _trim();
    _next();
  }

  void _trim() {
    if (_bytes <= capacity) return;
    for (final key in _cache.keys.toList()) {
      if (_bytes <= capacity) return;
      if (!_shown.containsKey(key)) _evict(_cache.remove(key)!);
    }
  }

  /// A página decodificada não fica na memória.
  void _evict(Uint8List bytes) {
    _bytes -= bytes.length;
    PaintingBinding.instance.imageCache.evict(MemoryImage(bytes));
  }

  void dispose() {
    _disposed = true;
    _queue.clear();
    for (final cancellation in _loading.values) {
      cancellation.cancel();
    }
    _loading.clear();
    _cache.values.toList().forEach(_evict);
    _cache.clear();
  }
}
