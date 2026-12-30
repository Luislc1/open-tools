// Ponte com o digitalizador no iOS (ios/Runner/Scanner*.swift).
//
// Depois de alterar este arquivo, gere o código de novo, dentro de app/:
//
//   dart run pigeon --input pigeons/scanner.dart
//   dart format .
//
// Os arquivos gerados são versionados e não se editam à mão.
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/features/doc_scanner/data/scanner.g.dart',
    swiftOut: 'ios/Runner/Scanner.g.swift',
    // `PigeonError` já é declarado em QrReader.g.swift.
    swiftOptions: SwiftOptions(includeErrorClass: false),
  ),
)
/// A câmera de documentos do iOS.
///
/// Os erros levam só um código fixo: `busy`, `unavailable`,
/// `permission-denied`, `out-of-space` ou `failed`.
@HostApi()
abstract class DocumentCameraApi {
  /// Abre a câmera, grava um JPEG por página em [folder] e devolve os caminhos
  /// na ordem das fotos, ou a lista vazia se a pessoa desistiu. A permissão da
  /// câmera só é pedida aqui.
  ///
  /// [folder] já existe e fica dentro da pasta temporária do app; o nome de
  /// cada página começa por [prefix], letras ou números seguidos de `_`. Fora
  /// disso, falha com `failed` sem olhar a câmera.
  ///
  /// Os arquivos não levam os dados da foto, e a orientação já vem aplicada aos
  /// pixels. Todas as páginas fotografadas são devolvidas. Com falha, nenhuma
  /// fica na pasta. Só um pedido por vez.
  @async
  List<String> scan(String folder, String prefix);
}

/// Só para o teste de integração, registrada apenas na compilação de depuração:
/// grava uma imagem como uma página da câmera, que o simulador não tem.
@HostApi()
abstract class ScannerPageTestApi {
  /// Lê [sourcePath], que está em [folder], e devolve o caminho da página
  /// gravada ali. As regras de [folder] e [prefix] são as de
  /// `DocumentCameraApi.scan`.
  String writePage(String sourcePath, String folder, String prefix);
}
