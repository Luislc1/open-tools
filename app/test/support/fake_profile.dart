import 'dart:async';

import 'package:app/app/profile/profile.dart';
import 'package:app/app/settings/theme_preference.dart';
import 'package:app/core/failure.dart';
import 'package:app/core/result.dart';

/// Perfil em memória. Com [broken], toda operação falha; com [gate], a escrita
/// espera.
class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository([this.stored = Profile.empty]);

  Profile stored;
  var broken = false;
  Completer<void>? gate;
  var writes = 0;

  @override
  Future<Result<Profile>> load() async =>
      broken ? const Err(StorageFailure()) : Ok(stored);

  @override
  Future<Result<void>> save(Profile profile) async {
    writes++;
    await gate?.future;
    if (broken) return const Err(StorageFailure());
    stored = profile;
    return const Ok(null);
  }

  @override
  Future<Result<void>> delete() => save(Profile.empty);
}

class FakeThemePreference implements ThemePreference {
  FakeThemePreference([this.stored = ThemeChoice.system]);

  ThemeChoice stored;
  var broken = false;

  @override
  Future<Result<ThemeChoice>> load() async =>
      broken ? const Err(StorageFailure()) : Ok(stored);

  @override
  Future<Result<void>> save(ThemeChoice choice) async {
    if (broken) return const Err(StorageFailure());
    stored = choice;
    return const Ok(null);
  }
}
