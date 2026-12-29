// Ponte com o detector de QR Code da Apple (ios/Runner/QrReader.swift).
//
// Depois de alterar este arquivo, gere o código de novo, dentro de app/:
//
//   dart run pigeon --input pigeons/qr_reader.dart
//   dart format .
//
// Os arquivos gerados são versionados e não se editam à mão.
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/features/qr_generator/data/readability/qr_reader.g.dart',
    swiftOut: 'ios/Runner/QrReader.g.swift',
  ),
)
@HostApi()
abstract class QrReaderApi {
  /// Texto de cada QR Code encontrado no PNG em [path]. Vazio quando não há
  /// código. Falha se o detector ou o arquivo não puderem ser usados.
  @async
  List<String> readQrCodes(String path);
}
