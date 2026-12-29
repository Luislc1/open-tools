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
    // Sem leitura, o menu segue na ordem de sempre.
    if (await _preference.load() case Ok(:final value)) {
      _ids = value.toSet().toList();
      _notify();
    }
  }

  /// Marca ou desmarca, e devolve como ficou.
  Future<bool> toggle(String id) async {
    // Antes de gravar, a leitura precisa terminar, para nada se perder.
    await load();
    final favorite = !_ids.contains(id);
    _ids = favorite
        ? [..._ids, id]
        : [
            for (final other in _ids)
              if (other != id) other,
          ];
    _changes++;
    _notify();
    final saved = await _preference.save(_ids);
    _saveFailed = saved is Err;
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
