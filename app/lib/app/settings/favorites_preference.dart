import 'package:shared_preferences/shared_preferences.dart';

import '../../core/failure.dart';
import '../../core/result.dart';

/// Os `id` das ferramentas favoritas, na ordem em que foram marcadas.
abstract interface class FavoritesPreference {
  /// Vazia se nada foi marcado. Falhas: [StorageFailure].
  Future<Result<List<String>>> load();

  /// Falhas: [StorageFailure].
  Future<Result<void>> save(List<String> ids);
}

final class SharedPreferencesFavoritesPreference
    implements FavoritesPreference {
  SharedPreferencesFavoritesPreference({this._preferences});

  static const key = 'app_favorites';

  // Criado no primeiro uso, dentro do `try`: sem o plugin, o construtor lança.
  SharedPreferencesAsync? _preferences;

  SharedPreferencesAsync get _prefs =>
      _preferences ??= SharedPreferencesAsync();

  @override
  Future<Result<List<String>>> load() async {
    try {
      return Ok(await _prefs.getStringList(key) ?? const []);
    } catch (_) {
      // Inclui `Error`: um valor de outro tipo na chave chega como `TypeError`.
      return const Err(StorageFailure());
    }
  }

  @override
  Future<Result<void>> save(List<String> ids) async {
    try {
      await _prefs.setStringList(key, ids);
      return const Ok(null);
    } catch (_) {
      return const Err(StorageFailure());
    }
  }
}
