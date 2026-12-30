/// Escolha de imagens com cópia para a pasta temporária de um módulo. Dart puro,
/// para o `domain/` e as telas poderem usar.
library;

import '../failure.dart';
import '../result.dart';

/// De onde vêm as imagens.
enum PhotoSource { gallery, files }

/// Falhas esperadas da escolha. Nenhuma leva caminho nem nome de arquivo.
sealed class PickFailure extends Failure {
  const PickFailure();
}

final class PickCancelled extends PickFailure {
  const PickCancelled();
}

final class PickOutOfSpace extends PickFailure {
  const PickOutOfSpace();
}

final class PickFailed extends PickFailure {
  const PickFailed();
}

/// Cópia de trabalho de um arquivo que a pessoa escolheu. O original nunca é
/// tocado.
///
/// [name] é dado da pessoa e não pode ir para log.
final class PickedCopy {
  const PickedCopy({required this.path, required this.name});

  final String path;

  /// Nome do arquivo original, com a extensão. Da galeria, ele não é conhecido
  /// e vem um nome genérico.
  final String name;
}

/// Os bytes já copiados, de um total que nunca é zero.
typedef PickProgressListener = void Function(int completed, int total);

/// O cancelamento de um pedido, ligado ao que o módulo usa.
final class PickCancellation {
  const PickCancellation({
    required this._isCancelled,
    required this.whenCancelled,
  });

  final bool Function() _isCancelled;

  /// Completa quando o pedido é cancelado.
  final Future<void> whenCancelled;

  bool get isCancelled => _isCancelled();
}

/// Escolhe imagens e cuida das cópias de trabalho.
///
/// A lista vem na ordem da escolha, e vazia se a pessoa desistiu. É tudo ou
/// nada: com `Err`, nenhuma cópia fica no aparelho.
///
/// `onProgress` só é chamado depois que o seletor do iOS devolve os arquivos.
/// Depois do cancelamento, o resultado é `Err(PickCancelled())`. Se o seletor
/// ainda não respondeu, a resposta sai na hora e o que ele entregar depois é
/// apagado.
///
/// Falhas: [PickFailure].
abstract interface class PhotoPicker {
  /// A escolha não pede permissão, e a cópia tem os bytes originais, no formato
  /// da imagem, que pode não ser JPEG, PNG nem HEIC: quem a usa confere.
  Future<Result<List<PickedCopy>>> pickImages(
    PhotoSource source, {
    PickProgressListener? onProgress,
    PickCancellation? cancellation,
  });

  /// Apaga as cópias. Só apaga o que está na pasta do módulo. Não falha: o que
  /// sobrar sai na próxima abertura.
  Future<void> discard(List<String> paths);
}
