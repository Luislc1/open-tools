import 'package:flutter/foundation.dart';

import '../../core/result.dart';
import 'profile.dart';

sealed class ProfileState {
  const ProfileState();
}

final class ProfileLoading extends ProfileState {
  const ProfileLoading();
}

/// Não deu para ler. Nada pode ser editado, para não gravar por cima.
final class ProfileUnavailable extends ProfileState {
  const ProfileUnavailable();
}

final class ProfileLoaded extends ProfileState {
  const ProfileLoaded(this.profile);

  final Profile profile;
}

/// O Perfil guardado, que a aba e a edição mostram.
class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel(this._repository);

  final ProfileRepository _repository;
  ProfileState _state = const ProfileLoading();
  Future<void>? _loading;
  bool _disposed = false;

  ProfileState get state => _state;

  /// Lê do aparelho. Chamadas repetidas reaproveitam a leitura em andamento.
  Future<void> load() => _loading ??= _load().whenComplete(() {
    _loading = null;
  });

  Future<void> _load() async {
    if (_state is ProfileUnavailable) _set(const ProfileLoading());
    final result = await _repository.load();
    _set(switch (result) {
      Ok(:final value) => ProfileLoaded(value),
      Err() => const ProfileUnavailable(),
    });
  }

  /// Se gravou.
  Future<bool> save(Profile profile) async {
    if (await _repository.save(profile) case Err()) return false;
    _set(ProfileLoaded(profile));
    return true;
  }

  /// Se apagou.
  Future<bool> delete() => save(Profile.empty);

  void _set(ProfileState next) {
    if (_disposed) return;
    _state = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

enum ProfileFormFailure { save, delete }

/// A edição: os erros dos campos e a gravação em andamento. O que está
/// digitado fica nos controllers da tela.
class ProfileFormViewModel extends ChangeNotifier {
  ProfileFormViewModel(this._store);

  final ProfileViewModel _store;
  Set<ProfileField> _invalid = const {};
  ProfileFormFailure? _failure;
  bool _busy = false;
  bool _disposed = false;

  Set<ProfileField> get invalid => _invalid;
  ProfileFormFailure? get failure => _failure;
  bool get busy => _busy;

  void edited(ProfileField field) {
    if (!_invalid.contains(field)) return;
    _invalid = {..._invalid}..remove(field);
    _notify();
  }

  /// Se gravou, e a tela pode fechar.
  Future<bool> save({
    required String name,
    required String phone,
    required String email,
  }) async {
    if (_busy) return false;
    switch (Profile.create(name: name, phone: phone, email: email)) {
      case Err(failure: InvalidProfile(:final fields)):
        _invalid = fields;
        _failure = null;
        _notify();
        return false;
      case Err():
        return false;
      case Ok(:final value):
        _invalid = const {};
        return _write(() => _store.save(value), ProfileFormFailure.save);
    }
  }

  /// Se apagou, e a tela pode fechar.
  Future<bool> delete() async {
    if (_busy) return false;
    return _write(_store.delete, ProfileFormFailure.delete);
  }

  Future<bool> _write(
    Future<bool> Function() action,
    ProfileFormFailure failure,
  ) async {
    _busy = true;
    _failure = null;
    _notify();
    final done = await action();
    _busy = false;
    _failure = done ? null : failure;
    _notify();
    return done;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
