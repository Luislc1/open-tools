import 'package:shared_preferences/shared_preferences.dart';

import '../../core/failure.dart';
import '../../core/result.dart';

/// Os temas, na ordem das opções do Perfil.
enum ThemeChoice { system, light, dark }

abstract interface class ThemePreference {
  /// [ThemeChoice.system] se nada foi escolhido. Falhas: [StorageFailure].
  Future<Result<ThemeChoice>> load();

  /// Falhas: [StorageFailure].
  Future<Result<void>> save(ThemeChoice choice);
}

final class SharedPreferencesThemePreference implements ThemePreference {
  SharedPreferencesThemePreference({this._preferences});

  static const key = 'app_theme';

  // Criado no primeiro uso, dentro do `try`: sem o plugin, o construtor lança.
  SharedPreferencesAsync? _preferences;

  SharedPreferencesAsync get _prefs =>
      _preferences ??= SharedPreferencesAsync();

  @override
  Future<Result<ThemeChoice>> load() async {
    try {
      final saved = await _prefs.getString(key);
      return Ok(ThemeChoice.values.asNameMap()[saved] ?? ThemeChoice.system);
    } catch (_) {
      // Inclui `Error`: um valor de outro tipo na chave chega como `TypeError`.
      return const Err(StorageFailure());
    }
  }

  @override
  Future<Result<void>> save(ThemeChoice choice) async {
    try {
      await _prefs.setString(key, choice.name);
      return const Ok(null);
    } catch (_) {
      return const Err(StorageFailure());
    }
  }
}
