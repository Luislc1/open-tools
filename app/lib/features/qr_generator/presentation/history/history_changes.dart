import 'package:flutter/foundation.dart';

/// Avisa que o histórico, ou a opção de guardá-lo, mudou. A aba, o Perfil e a
/// exportação usam a mesma instância.
class HistoryChanges extends ChangeNotifier {
  Object? _source;

  /// Quem fez a última mudança, para não reagir à própria.
  Object? get source => _source;

  void announce([Object? source]) {
    _source = source;
    notifyListeners();
  }
}
