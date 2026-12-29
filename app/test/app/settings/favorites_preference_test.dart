import 'package:app/app/settings/favorites_preference.dart';
import 'package:app/core/failure.dart';
import 'package:app/core/result.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// `SharedPreferencesAsync` é `@immutable`, mas o falso precisa mudar.
// ignore: must_be_immutable
class _Preferences extends Fake implements SharedPreferencesAsync {
  final values = <String, Object>{};
  var broken = false;

  @override
  Future<List<String>?> getStringList(String key) async {
    if (broken) throw PlatformException(code: 'x');
    return values[key] as List<String>?;
  }

  @override
  Future<void> setStringList(String key, List<String> value) async {
    if (broken) throw PlatformException(code: 'x');
    values[key] = value;
  }
}

void main() {
  late _Preferences stored;
  late SharedPreferencesFavoritesPreference preference;

  setUp(() {
    stored = _Preferences();
    preference = SharedPreferencesFavoritesPreference(preferences: stored);
  });

  Future<List<String>> load() async => switch (await preference.load()) {
    Ok(:final value) => value,
    Err() => fail('a leitura falhou'),
  };

  test('sem nada guardado, a lista vem vazia', () async {
    expect(await load(), isEmpty);
  });

  test('guarda os id na ordem', () async {
    expect(await preference.save(['pdf', 'qr']), isA<Ok<void>>());

    expect(await load(), ['pdf', 'qr']);
    expect(stored.values.keys, [SharedPreferencesFavoritesPreference.key]);
  });

  test('plugin que falha vira StorageFailure', () async {
    stored.broken = true;

    expect(
      await preference.load(),
      isA<Err<List<String>>>().having(
        (e) => e.failure,
        'failure',
        isA<StorageFailure>(),
      ),
    );
    expect(await preference.save(['qr']), isA<Err<void>>());
  });

  test('valor de outro tipo na chave vira StorageFailure', () async {
    stored.values[SharedPreferencesFavoritesPreference.key] = 'qr';

    expect(await preference.load(), isA<Err<List<String>>>());
  });

  test('sem o plugin, falha em vez de lançar', () async {
    final real = SharedPreferencesFavoritesPreference();

    expect(await real.load(), isA<Err<List<String>>>());
    expect(await real.save(['qr']), isA<Err<void>>());
  });
}
