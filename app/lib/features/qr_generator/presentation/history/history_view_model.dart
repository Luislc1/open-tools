import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/result.dart';
import '../../domain/history_preference.dart';
import '../../domain/history_repository.dart';
import '../../domain/qr_encoder.dart';
import '../../domain/qr_matrix.dart';
import 'history_changes.dart';

sealed class HistoryState {
  const HistoryState();
}

final class HistoryLoading extends HistoryState {
  const HistoryLoading();
}

final class HistoryUnavailable extends HistoryState {
  const HistoryUnavailable();
}

final class HistoryLoaded extends HistoryState {
  const HistoryLoaded({
    required this.entries,
    required this.enabled,
    required this.hasMore,
  });

  final List<HistoryEntry> entries;
  final bool enabled;
  final bool hasMore;

  HistoryLoaded copyWith({
    List<HistoryEntry>? entries,
    bool? enabled,
    bool? hasMore,
  }) => HistoryLoaded(
    entries: entries ?? this.entries,
    enabled: enabled ?? this.enabled,
    hasMore: hasMore ?? this.hasMore,
  );
}

/// A ação que não deu certo e que a tela deve explicar.
enum HistoryActionError { delete, clear, enable }

/// Um item pronto para reabrir.
final class HistoryReopen {
  const HistoryReopen(this.entry, {this.logoFailed = false});

  /// Com o logo, se ele pôde ser lido.
  final HistoryEntry entry;

  /// O logo não pôde ser lido: o código abre sem ele.
  final bool logoFailed;
}

class HistoryViewModel extends ChangeNotifier {
  HistoryViewModel({
    required this._repository,
    required this._preference,
    required this._encoder,
    required this._changes,
    this.pageSize = 30,
  }) {
    _changes.addListener(_onChange);
    _reload();
  }

  final HistoryRepository _repository;
  final HistoryPreference _preference;
  final QrEncoder _encoder;
  final HistoryChanges _changes;
  final int pageSize;

  final _matrices = <String, QrMatrix?>{};

  HistoryState _state = const HistoryLoading();
  HistoryActionError? _actionError;
  bool _loadingMore = false;
  bool _reloading = false;
  bool _moreFailed = false;

  /// A ação em andamento, se houver.
  Completer<void>? _working;
  bool _opening = false;
  bool _disposed = false;

  /// Cresce a cada recarga: a resposta de uma consulta antiga é descartada.
  int _generation = 0;

  HistoryState get state => _state;
  HistoryActionError? get actionError => _actionError;
  bool get moreFailed => _moreFailed;

  /// O código da miniatura, calculado uma vez, quando o item aparece. Rede
  /// Wi-Fi não tem: o código levaria a senha, que não é guardada.
  QrMatrix? thumbnail(HistoryEntry entry) =>
      _matrices.putIfAbsent(entry.id, () {
        final content = switch (entry.content) {
          HistoryLink(:final content) => content,
          HistoryText(:final content) => content,
          HistoryContact(:final content) => content,
          HistoryWifi() => null,
        };
        if (content == null) return null;
        return switch (_encoder.encode(content)) {
          Ok(:final value) => value,
          Err() => null,
        };
      });

  /// Tenta ler de novo, a pedido da pessoa.
  Future<void> load() {
    _actionError = null;
    return _reload();
  }

  /// Lê a primeira página e a opção. Com a lista já na tela, ela fica até a
  /// nova chegar.
  Future<void> _reload() async {
    final generation = ++_generation;
    _loadingMore = false;
    _moreFailed = false;
    _reloading = true;
    if (_state is! HistoryLoaded) _set(const HistoryLoading());
    final enabled = await _preference.isEnabled();
    final page = await _repository.list(limit: pageSize);
    if (generation != _generation) return;
    _reloading = false;
    _set(switch ((enabled, page)) {
      (Ok(value: final enabled), Ok(value: final entries)) => HistoryLoaded(
        entries: entries,
        enabled: enabled,
        hasMore: entries.length == pageSize,
      ),
      _ => const HistoryUnavailable(),
    });
  }

  Future<void> loadMore() async {
    final current = _state;
    // Durante uma recarga a lista vai ser trocada: a página pedida a partir
    // dela pularia itens.
    if (_loadingMore ||
        _reloading ||
        current is! HistoryLoaded ||
        !current.hasMore ||
        current.entries.isEmpty) {
      return;
    }
    final generation = _generation;
    _loadingMore = true;
    _moreFailed = false;
    _notify();
    final page = await _repository.list(
      limit: pageSize,
      after: current.entries.last,
    );
    if (generation != _generation) return;
    _loadingMore = false;
    final latest = _state;
    if (latest is! HistoryLoaded) return;
    switch (page) {
      case Ok(:final value):
        _set(
          latest.copyWith(
            entries: [...latest.entries, ...value],
            hasMore: value.length == pageSize,
          ),
        );
      case Err():
        _moreFailed = true;
        _notify();
    }
  }

  Future<void> delete(HistoryEntry entry) async {
    final current = _state;
    if (_busy || current is! HistoryLoaded) return;
    _begin();
    _actionError = null;
    final Result<void> result;
    // Uma página pedida antes ainda traria o item apagado. Se era uma recarga,
    // ela é pedida de novo depois.
    final stale = _reloading;
    _reloading = false;
    _generation++;
    _loadingMore = false;
    _set(
      current.copyWith(
        entries: [
          for (final other in current.entries)
            if (other.id != entry.id) other,
        ],
      ),
    );
    try {
      result = await _repository.delete(entry.id);
    } finally {
      _end();
    }
    _changes.announce(this);
    if (_disposed) return;
    final left = _state;
    if (result is Err) {
      _actionError = HistoryActionError.delete;
      await _reload();
      await _finishDelete(entry);
    } else if (stale ||
        (left is HistoryLoaded && left.entries.isEmpty && left.hasMore)) {
      await _reload();
    }
  }

  /// O item pode ter saído da lista e o logo dele ter ficado: o mesmo apagar é
  /// repetido uma vez. Nunca apaga outro item.
  Future<void> _finishDelete(HistoryEntry entry) async {
    final current = _state;
    if (_disposed ||
        _busy ||
        current is! HistoryLoaded ||
        current.entries.any((other) => other.id == entry.id)) {
      return;
    }
    _begin();
    final Result<void> result;
    try {
      result = await _repository.delete(entry.id);
    } finally {
      _end();
    }
    _changes.announce(this);
    if (result is Ok) {
      _actionError = null;
      _notify();
    }
  }

  Future<void> clear() async {
    // Já confirmado pela pessoa: espera a ação em andamento, em vez de ser
    // ignorado.
    while (_working != null) {
      await _working!.future;
    }
    _begin();
    _actionError = null;
    final Result<void> result;
    try {
      result = await _repository.clear();
    } finally {
      _end();
    }
    _changes.announce(this);
    if (result is Err) _actionError = HistoryActionError.clear;
    _matrices.clear();
    await _reload();
  }

  Future<void> enable() async {
    if (_busy) return;
    _begin();
    _actionError = null;
    final Result<void> result;
    try {
      result = await _preference.setEnabled(true);
    } finally {
      _end();
    }
    final current = _state;
    switch (result) {
      case Ok():
        _changes.announce(this);
        if (current is HistoryLoaded) _set(current.copyWith(enabled: true));
      case Err():
        _actionError = HistoryActionError.enable;
        _notify();
    }
  }

  /// O item com o logo, ou `null` se outro já estiver abrindo.
  Future<HistoryReopen?> reopen(HistoryEntry entry) async {
    if (_opening) return null;
    _opening = true;
    final logo = await _repository.loadLogo(entry.id);
    _opening = false;
    if (_disposed) return null;
    return switch (logo) {
      Ok(:final value) => HistoryReopen(
        HistoryEntry(
          id: entry.id,
          createdAt: entry.createdAt,
          content: entry.content,
          style: entry.style.withLogo(value),
        ),
      ),
      Err() => HistoryReopen(entry, logoFailed: true),
    };
  }

  void _onChange() {
    if (_changes.source != this) load();
  }

  bool get _busy => _working != null;

  void _begin() => _working = Completer<void>();

  void _end() {
    _working?.complete();
    _working = null;
  }

  void _set(HistoryState state) {
    _state = state;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _changes.removeListener(_onChange);
    super.dispose();
  }
}
