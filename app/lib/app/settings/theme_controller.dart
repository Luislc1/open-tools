import 'package:material_ui/material_ui.dart';

import '../../core/result.dart';
import 'theme_preference.dart';

/// O tema em uso, acima da navegação.
class ThemeController extends ChangeNotifier {
  ThemeController(this._preference);

  final ThemePreference _preference;
  ThemeChoice _choice = ThemeChoice.system;

  ThemeChoice get choice => _choice;

  ThemeMode get mode => switch (_choice) {
    ThemeChoice.system => ThemeMode.system,
    ThemeChoice.light => ThemeMode.light,
    ThemeChoice.dark => ThemeMode.dark,
  };

  /// Antes da primeira tela, para ela já sair no tema certo. Se a leitura
  /// falhar, o app segue o sistema.
  Future<void> load() async {
    if (await _preference.load() case Ok(:final value)) {
      _choice = value;
      notifyListeners();
    }
  }

  /// Aplica na hora. Devolve se a escolha também ficou guardada.
  Future<bool> select(ThemeChoice choice) async {
    _choice = choice;
    notifyListeners();
    return await _preference.save(choice) is Ok;
  }
}
