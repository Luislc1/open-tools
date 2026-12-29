import '../../../core/result.dart';
import 'history_repository.dart';

/// A escolha de guardar ou não o histórico. Começa ligada.
///
/// Desligar não apaga o que já foi salvo.
abstract interface class HistoryPreference {
  /// Falhas: [HistoryReadFailed].
  Future<Result<bool>> isEnabled();

  /// Falhas: [HistoryWriteFailed].
  Future<Result<void>> setEnabled(bool enabled);
}
