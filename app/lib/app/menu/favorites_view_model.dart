import 'package:flutter/foundation.dart';

import '../../core/module/tool_module.dart';
import '../../core/result.dart';
import '../settings/favorites_preference.dart';

/// Os favoritos do início. Um `id` sem módulo registrado fica guardado, mas
/// não aparece.
class FavoritesViewModel extends ChangeNotifier {
  FavoritesViewModel(this._preference);

  final FavoritesPreference _preference;
  List<String> _ids = const [];
  Future<void>? _loading;
  bool _loaded = false;
  int _changes = 0;
  bool _saveFailed = false;
  bool _disposed = false;

  /// Quantas vezes a pessoa marcou ou desmarcou: separa a troca de lugar
  /// pedida por ela da que vem da leitura.
  int get changes => _changes;

  /// A última escolha vale na tela, mas não foi guardada.
  bool get saveFailed => _saveFailed;

  bool isFavorite(String id) => _ids.contains(id);

  /// Favoritas primeiro, na ordem em que foram marcadas; as outras como vieram.
  List<ToolModule> ordered(List<ToolModule> modules) {
    final byId = {for (final module in modules) module.id: module};
    return [
      for (final id in _ids) ?byId[id],
      for (final module in modules)
        if (!_ids.contains(module.id)) module,
    ];
  }

  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    switch (await _preference.load()) {
      case Ok(:final value):
        _ids = value.toSet().toList();
        _loaded = true;
        _notify();
      case Err():
        // O menu segue como está, e a próxima marcação tenta ler de novo.
        _loading = null;
    }
  }

  /// Marca ou desmarca, e devolve como ficou.
  Future<bool> toggle(String id) async {
    // O que a pessoa pediu vale pelo que ela via ao tocar.
    final favorite = !_ids.contains(id);
    // Antes de gravar, a leitura precisa terminar, para nada se perder.
    await load();
    _ids = [
      for (final other in _ids)
        if (other != id) other,
      if (favorite) id,
    ];
    _changes++;
    _notify();
    // Sem ter lido, gravar apagaria o que está guardado.
    _saveFailed = !_loaded || await _preference.save(_ids) is Err;
    _notify();
    return favorite;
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
