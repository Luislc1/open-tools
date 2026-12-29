import 'package:shared_preferences/shared_preferences.dart';

import '../../core/failure.dart';
import '../../core/result.dart';

/// Os `id` das ferramentas favoritas, na ordem em que foram marcadas.
abstract interface class FavoritesPreference {
  /// Vazia se nada foi marcado ou se o guardado não for uma lista de textos.
  /// Falhas: [StorageFailure].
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
    } on TypeError {
      // Outro tipo na chave: não há o que preservar, e a próxima marcação a
      // regrava.
      return const Ok([]);
    } catch (_) {
      // Inclui os outros `Error`, como o de um aparelho sem o plugin.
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
