/// Falha esperada, devolvida em um `Err`.
///
/// Não é `sealed` de propósito: cada módulo declara as próprias falhas sem
/// editar este arquivo. Para um `switch` exaustivo, o módulo cria a sua
/// subclasse `sealed`.
abstract class Failure {
  const Failure();
}

/// O dado informado não é válido.
final class InvalidInput extends Failure {
  const InvalidInput(this.reason);

  final String reason;
}

/// Não foi possível ler ou gravar no aparelho.
final class StorageFailure extends Failure {
  const StorageFailure();
}
