// Ponte com o seletor de fotos do iOS (ios/Runner/PhotoPicker.swift).
//
// Depois de alterar este arquivo, gere o código de novo, dentro de app/:
//
//   dart run pigeon --input pigeons/photos.dart
//   dart format .
//
// Os arquivos gerados são versionados e não se editam à mão.
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/core/photos/photos.g.dart',
    swiftOut: 'ios/Runner/Photos.g.swift',
    // `PigeonError` já é declarado em QrReader.g.swift.
    swiftOptions: SwiftOptions(includeErrorClass: false),
  ),
)
/// O seletor de fotos do iOS. Não pede permissão.
///
/// Os erros levam só um código fixo: `busy`, `cancelled`, `out-of-space` ou
/// `failed`.
@HostApi()
abstract class PhotoPickerApi {
  /// Copia as fotos escolhidas para [folder] e devolve os caminhos na ordem da
  /// escolha, ou a lista vazia se a pessoa desistiu. [folder] já existe e fica
  /// dentro da pasta temporária do app; o nome de cada cópia começa por
  /// [prefix], letras ou números seguidos de `_`. Fora disso, falha sem abrir o
  /// seletor.
  ///
  /// As cópias têm os bytes originais, sem conversão: podem vir em um formato
  /// que quem pediu não aceita. JPEG, PNG e HEIC têm preferência quando a foto
  /// existe em mais de um. Com falha, nenhuma cópia fica na pasta. Só um pedido
  /// por vez.
  @async
  List<String> pickPhotos(String folder, String prefix);

  /// Interrompe a cópia do pedido em andamento, que apaga o que gravou e falha
  /// com `cancelled`. O seletor aberto não é fechado: nada é copiado quando a
  /// pessoa o fechar. Sem pedido, não faz nada.
  @async
  void cancelPickPhotos();
}
