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

  /// Do mais novo para o mais antigo. Para a página seguinte, passe em [after]
  /// o último item recebido: o que for salvo ou apagado entre as páginas não
  /// repete nem pula os outros, e [after] vale mesmo que já tenha sido apagado.
  /// O fim é uma página com menos de [limit] itens. [limit] vai de 1 a
  /// [maxPageSize]; fora disso é erro de programação. Itens que não dá para ler
  /// são pulados e não contam em [limit].
  ///
  /// Os itens vêm sem logo, para a página não carregar todas as imagens: para
  /// reabrir um, peça o logo em [loadLogo]. Falhas: [HistoryReadFailed].
  Future<Result<List<HistoryEntry>>> list({
    int limit = maxPageSize,
    HistoryEntry? after,
  });

  /// O logo salvo do item, ou `null` se ele não tiver um que se possa usar.
  /// Um [id] que não existe não é falha. Falhas: [HistoryReadFailed].
  Future<Result<QrLogo?>> loadLogo(String id);

  /// Cria o item, com identificador e data. Devolve `Ok(null)`, sem gravar
  /// nada, se a pessoa desativou o histórico (ver `HistoryPreference`).
  /// Falhas: [HistoryWriteFailed].
  Future<Result<HistoryEntry?>> save({
    required HistoryContent content,
    required QrStyle style,
  });

  /// Apaga também o logo salvo. Um [id] que não existe não é falha.
  /// Falhas: [HistoryWriteFailed]. O item pode já ter saído da lista quando só
  /// o logo não pôde ser apagado: recarregue a lista e tente de novo.
  Future<Result<void>> delete(String id);

  /// Apaga todos os itens e logos. Falhas: [HistoryWriteFailed].
  Future<Result<void>> clear();
}
