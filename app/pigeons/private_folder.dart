// Ponte que mantém a pasta dos dados pessoais fora do backup
// (ios/Runner/PrivateFolder.swift).
//
// Depois de alterar este arquivo, gere o código de novo, dentro de app/:
//
//   dart run pigeon --input pigeons/private_folder.dart
//   dart format .
//
// Os arquivos gerados são versionados e não se editam à mão.
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/core/storage/private_folder.g.dart',
    swiftOut: 'ios/Runner/PrivateFolder.g.swift',
    // `PigeonError` já é declarado em QrReader.g.swift.
    swiftOptions: SwiftOptions(includeErrorClass: false),
  ),
)
@HostApi()
abstract class PrivateFolderApi {
  /// Cria a pasta em [path], se faltar, marca para ficar fora do backup e
  /// devolve a marca lida de volta. Só aceita pastas dentro de Application
  /// Support do app.
  bool excludeFromBackup(String path);

  /// A marca gravada na pasta em [path], sem alterar nada. Mesma restrição de
  /// lugar.
  bool isExcludedFromBackup(String path);
}
