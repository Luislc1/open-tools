import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/result.dart';
import '../../domain/history_preference.dart';
import '../../domain/history_repository.dart';

/// [HistoryPreference] em `shared_preferences`.
final class SharedPreferencesHistoryPreference implements HistoryPreference {
  SharedPreferencesHistoryPreference({this._preferences});

  static const key = 'qr_history_enabled';

  // Criado no primeiro uso, dentro do `try`: sem o plugin, o construtor lança.
  SharedPreferencesAsync? _preferences;

  SharedPreferencesAsync get _prefs =>
      _preferences ??= SharedPreferencesAsync();

  @override
  Future<Result<bool>> isEnabled() async {
    try {
      return Ok(await _prefs.getBool(key) ?? true);
    } catch (_) {
      // Inclui `Error`: um valor de outro tipo na chave chega como `TypeError`.
      return const Err(HistoryReadFailed());
    }
  }

  @override
  Future<Result<void>> setEnabled(bool enabled) async {
    try {
      await _prefs.setBool(key, enabled);
      return const Ok(null);
    } catch (_) {
      return const Err(HistoryWriteFailed());
    }
  }
}
