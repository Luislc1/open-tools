import 'package:app/app/menu/favorites_view_model.dart';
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
    // Como o plugin: outro tipo na chave chega como `TypeError`.
    return (values[key] as List<Object?>?)?.cast<String>().toList();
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

  for (final (name, value) in <(String, Object)>[
    ('um texto', 'qr'),
    ('uma lista de números', <int>[1]),
  ]) {
    test('$name na chave vale como lista vazia e é regravado', () async {
      stored.values[SharedPreferencesFavoritesPreference.key] = value;
      expect(await load(), isEmpty);

      final model = FavoritesViewModel(preference);
      await model.toggle('pdf');

      expect(model.saveFailed, isFalse);
      expect(await load(), ['pdf']);
    });
  }

  test('com o armazenamento falhando, a escolha fica só na tela', () async {
    stored.values[SharedPreferencesFavoritesPreference.key] = ['qr'];
    stored.broken = true;
    final model = FavoritesViewModel(preference);

    await model.toggle('pdf');

    expect(model.isFavorite('pdf'), isTrue);
    expect(model.saveFailed, isTrue);
    expect(stored.values[SharedPreferencesFavoritesPreference.key], ['qr']);
  });

  test('sem o plugin, falha em vez de lançar', () async {
    final real = SharedPreferencesFavoritesPreference();

    expect(await real.load(), isA<Err<List<String>>>());
    expect(await real.save(['qr']), isA<Err<void>>());
  });
}
