/// Andamento e cancelamento das operações demoradas do digitalizador. As regras
/// são as mesmas do PDF, repetidas aqui porque um módulo não importa outro.
///
/// Vale para a exportação, que recebe `onProgress` e `cancellation`:
///
/// - `onProgress` recebe [ScanProcessing] sem voltar atrás e, no máximo uma
///   vez, [ScanSaving], que é o último aviso. Nada chega depois que o `Future`
///   termina.
/// - A operação é tudo ou nada: com `Err`, nenhum arquivo gerado fica no
///   aparelho. Os arquivos de trabalho das páginas não são tocados.
/// - Depois de `cancel`, o resultado é sempre `Err(ScanCancelled())`, mesmo que
///   a geração chegue ao fim. Se a gravação final já começou, ela não é
///   interrompida: a operação espera terminar, apaga o que gravou e só então
///   responde.
/// - Se o cancelamento já vier feito, nada é processado.
/// - Os arquivos gerados, inclusive os incompletos, ficam na pasta temporária
///   do digitalizador, limpa na próxima abertura. Isso cobre o app encerrado no
///   meio da operação.
///
/// A detecção de cantos e a prévia só recebem `cancellation`, e depois de
/// `cancel` também devolvem `Err(ScanCancelled())`.
library;

import 'dart:async';

/// Pedido de cancelamento de uma operação. Serve para uma só: depois de
/// cancelado, não volta atrás.
final class ScanCancellation {
  final _cancelled = Completer<void>();

  bool get isCancelled => _cancelled.isCompleted;

  /// Completa no primeiro [cancel], para avisar o motor.
  Future<void> get whenCancelled => _cancelled.future;

  /// Chamar de novo não faz nada.
  void cancel() {
    if (!isCancelled) _cancelled.complete();
  }
}

sealed class ScanProgress {
  const ScanProgress();
}

/// Preparando o resultado. Ainda dá para interromper.
final class ScanProcessing extends ScanProgress {
  const ScanProcessing({required this.completed, required this.total})
    : assert(total > 0),
      assert(completed >= 0 && completed <= total);

  /// Quantas páginas já foram preparadas.
  final int completed;
  final int total;

  /// De 0 a 1.
  double get fraction => completed / total;
}

/// A gravação final começou e não pode ser interrompida.
final class ScanSaving extends ScanProgress {
  const ScanSaving();
}

typedef ScanProgressListener = void Function(ScanProgress progress);
