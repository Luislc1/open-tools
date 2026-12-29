import 'package:app/features/qr_generator/data/history/shared_preferences_history_preference.dart';
import 'package:app/features/qr_generator/domain/history_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/results.dart';

// `SharedPreferencesAsync` é `@immutable`, mas o falso precisa mudar.
// ignore: must_be_immutable
class _Preferences extends Fake implements SharedPreferencesAsync {
  final values = <String, Object>{};
  var broken = false;
  Error? error;

  @override
  Future<bool?> getBool(String key) async {
    if (error case final error?) throw error;
    if (broken) throw PlatformException(code: 'x');
    return values[key] as bool?;
  }

  @override
  Future<void> setBool(String key, bool value) async {
    if (error case final error?) throw error;
    if (broken) throw PlatformException(code: 'x');
    values[key] = value;
  }
}

void main() {
  late _Preferences stored;
  late SharedPreferencesHistoryPreference preference;

  setUp(() {
    stored = _Preferences();
    preference = SharedPreferencesHistoryPreference(preferences: stored);
  });

  test('começa ligada e guarda a escolha', () async {
    expect(ok(await preference.isEnabled()), isTrue);

    ok(await preference.setEnabled(false));

    expect(ok(await preference.isEnabled()), isFalse);
    expect(stored.values, {SharedPreferencesHistoryPreference.key: false});
  });

  test('falhas viram Failure', () async {
    stored.broken = true;

    expect(err(await preference.isEnabled()), isA<HistoryReadFailed>());
    expect(err(await preference.setEnabled(true)), isA<HistoryWriteFailed>());

    // Um `Error`, e não uma `Exception`, também vira falha.
    stored.error = StateError('x');
    expect(err(await preference.isEnabled()), isA<HistoryReadFailed>());
    expect(err(await preference.setEnabled(true)), isA<HistoryWriteFailed>());
  });

  test('valor de outro tipo na chave vira falha', () async {
    stored.values[SharedPreferencesHistoryPreference.key] = 'sim';

    expect(err(await preference.isEnabled()), isA<HistoryReadFailed>());
  });
}
