/// Andamento e cancelamento das operações que geram arquivos (RF-24).
///
/// Vale para toda operação que recebe `onProgress` e `cancellation`:
///
/// - `onProgress` recebe [PdfProcessing] sem voltar atrás e, no máximo uma vez,
///   [PdfSaving], que é o último aviso. Nada chega depois que o `Future` termina.
/// - A operação é tudo ou nada: com `Err`, nenhum arquivo gerado fica no
///   aparelho.
/// - Depois de `cancel`, o resultado é sempre `Err(PdfCancelled())`, mesmo que
///   a geração chegue ao fim. Se a gravação final já começou, ela não é
///   interrompida: a operação espera terminar, apaga o que gravou e só então
///   responde.
/// - Se o cancelamento já vier feito, nada é processado.
/// - Os arquivos gerados, inclusive os incompletos, ficam numa pasta temporária
///   própria do app, limpa na próxima abertura. Isso cobre o app encerrado no
///   meio da operação.
library;

import 'dart:async';

/// Pedido de cancelamento de uma operação. Serve para uma só: depois de
/// cancelado, não volta atrás.
final class PdfCancellation {
  final _cancelled = Completer<void>();

  bool get isCancelled => _cancelled.isCompleted;

  /// Completa no primeiro [cancel], para avisar o motor.
  Future<void> get whenCancelled => _cancelled.future;

  /// Chamar de novo não faz nada.
  void cancel() {
    if (!isCancelled) _cancelled.complete();
  }
}

sealed class PdfProgress {
  const PdfProgress();
}

/// Preparando o resultado. Ainda dá para interromper.
final class PdfProcessing extends PdfProgress {
  const PdfProcessing({required this.completed, required this.total})
    : assert(total > 0),
      assert(completed >= 0 && completed <= total);

  /// Quantos passos já foram feitos, como páginas, arquivos ou imagens.
  final int completed;
  final int total;

  /// De 0 a 1.
  double get fraction => completed / total;
}

/// A gravação final começou e não pode ser interrompida.
final class PdfSaving extends PdfProgress {
  const PdfSaving();
}

typedef PdfProgressListener = void Function(PdfProgress progress);
