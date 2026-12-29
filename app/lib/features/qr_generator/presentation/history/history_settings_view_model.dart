import 'package:flutter/foundation.dart';

import '../../../../core/result.dart';
import '../../domain/history_preference.dart';
import '../../domain/history_repository.dart';
import 'history_changes.dart';

/// O resultado da última ação, para a tela dizer o que houve.
enum HistorySettingsMessage { toggleFailed, erased, eraseFailed }

class HistorySettingsViewModel extends ChangeNotifier {
  HistorySettingsViewModel({
    required this._repository,
    required this._preference,
    required this._changes,
  }) {
    _changes.addListener(_onChange);
    load();
  }

  final HistoryRepository _repository;
  final HistoryPreference _preference;
  final HistoryChanges _changes;

  bool? _enabled;
  bool _unavailable = false;
  bool _busy = false;
  bool _disposed = false;
  HistorySettingsMessage? _message;

  /// `null` enquanto a opção não foi lida.
  bool? get enabled => _enabled;
  bool get unavailable => _unavailable;
  HistorySettingsMessage? get message => _message;

  Future<void> load() async {
    switch (await _preference.isEnabled()) {
      case Ok(:final value):
        _enabled = value;
        _unavailable = false;
      case Err():
        _enabled = null;
        _unavailable = true;
    }
    _notify();
  }

  Future<void> toggle() async {
    final current = _enabled;
    if (_busy || current == null) return;
    _busy = true;
    _message = null;
    final Result<void> result;
    try {
      result = await _preference.setEnabled(!current);
    } finally {
      _busy = false;
    }
    switch (result) {
      case Ok():
        _enabled = !current;
        _changes.announce(this);
      case Err():
        _message = HistorySettingsMessage.toggleFailed;
    }
    _notify();
  }

  Future<void> erase() async {
    if (_busy) return;
    _busy = true;
    _message = null;
    final Result<void> result;
    try {
      result = await _repository.clear();
    } finally {
      _busy = false;
    }
    _message = result is Err
        ? HistorySettingsMessage.eraseFailed
        : HistorySettingsMessage.erased;
    // Mesmo na falha, parte pode ter sido apagada.
    _changes.announce(this);
    _notify();
  }

  void _onChange() {
    if (_changes.source == this) return;
    // O que foi dito sobre o histórico pode não valer mais.
    _message = null;
    load();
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
