import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/result.dart';
import '../../domain/history_preference.dart';
import '../../domain/history_repository.dart';

/// [HistoryPreference] em `shared_preferences`.
final class SharedPreferencesHistoryPreference implements HistoryPreference {
  SharedPreferencesHistoryPreference({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const key = 'qr_history_enabled';

  final SharedPreferencesAsync _preferences;

  @override
  Future<Result<bool>> isEnabled() async {
    try {
      return Ok(await _preferences.getBool(key) ?? true);
    } catch (_) {
      // Inclui `Error`: um valor de outro tipo na chave chega como `TypeError`.
      return const Err(HistoryReadFailed());
    }
  }

  @override
  Future<Result<void>> setEnabled(bool enabled) async {
    try {
      await _preferences.setBool(key, enabled);
      return const Ok(null);
    } catch (_) {
      return const Err(HistoryWriteFailed());
    }
  }
}
