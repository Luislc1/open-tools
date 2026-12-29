import '../../../core/failure.dart';
import '../../../core/result.dart';
import 'history_entry.dart';

export 'history_entry.dart';

sealed class HistoryFailure extends Failure {
  const HistoryFailure();
}

final class HistoryReadFailed extends HistoryFailure {
  const HistoryReadFailed();
}

final class HistoryWriteFailed extends HistoryFailure {
  const HistoryWriteFailed();
}

abstract interface class HistoryRepository {
  static const maxPageSize = 100;

  /// Do mais novo para o mais antigo. [limit] vai de 1 a [maxPageSize]; fora
  /// disso é erro de programação. Falhas: [HistoryReadFailed].
  Future<Result<List<HistoryEntry>>> list({
    int limit = maxPageSize,
    int offset = 0,
  });

  /// Cria o item, com identificador e data. Falhas: [HistoryWriteFailed].
  Future<Result<HistoryEntry>> save({
    required HistoryContent content,
    required QrStyle style,
  });

  /// Apaga também o logo salvo. Um [id] que não existe não é falha.
  /// Falhas: [HistoryWriteFailed].
  Future<Result<void>> delete(String id);

  /// Falhas: [HistoryWriteFailed].
  Future<Result<void>> clear();
}
