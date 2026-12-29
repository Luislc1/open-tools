import 'package:app/app/settings/theme_controller.dart';
import 'package:app/app/settings/theme_preference.dart';
import 'package:app/core/result.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

// `SharedPreferencesAsync` é `@immutable`, mas o falso precisa mudar.
// ignore: must_be_immutable
class _Preferences extends Fake implements SharedPreferencesAsync {
  final values = <String, Object>{};
  var broken = false;

  @override
  Future<String?> getString(String key) async {
    if (broken) throw PlatformException(code: 'x');
    return values[key] as String?;
  }

  @override
  Future<void> setString(String key, String value) async {
    if (broken) throw PlatformException(code: 'x');
    values[key] = value;
  }
}

void main() {
  late _Preferences stored;
  late SharedPreferencesThemePreference preference;

  setUp(() {
    stored = _Preferences();
    preference = SharedPreferencesThemePreference(preferences: stored);
  });

  test('a escolha permanece, e só ela é gravada', () async {
    final controller = ThemeController(preference);
    await controller.load();
    expect(controller.mode, ThemeMode.system);

    expect(await controller.select(ThemeChoice.dark), isTrue);

    final reopened = ThemeController(preference);
    await reopened.load();
    expect(reopened.mode, ThemeMode.dark);
    expect(stored.values, {SharedPreferencesThemePreference.key: 'dark'});
  });

  test('valor estranho ou leitura com falha seguem o sistema', () async {
    stored.values[SharedPreferencesThemePreference.key] = 'roxo';
    expect((await preference.load() as Ok).value, ThemeChoice.system);

    for (final value in <Object>[7, 'dark']) {
      stored.values[SharedPreferencesThemePreference.key] = value;
      stored.broken = value == 'dark';
      final controller = ThemeController(preference);
      await controller.load();
      expect(controller.mode, ThemeMode.system);
    }
    expect(await preference.save(ThemeChoice.light), isA<Err<void>>());
  });

  test('sem o plugin, o app segue o sistema em vez de quebrar', () async {
    final controller = ThemeController(SharedPreferencesThemePreference());

    await controller.load();

    expect(controller.mode, ThemeMode.system);
    expect(await controller.select(ThemeChoice.light), isFalse);
    expect(controller.mode, ThemeMode.light);
  });
}
