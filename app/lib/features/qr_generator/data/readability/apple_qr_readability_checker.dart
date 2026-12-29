import 'dart:async';

import '../../../../core/result.dart';
import '../../domain/qr_readability_checker.dart';
import 'qr_reader.g.dart';

/// Confere a leitura com o detector da Apple. O texto esperado não sai do Dart,
/// e nada é guardado nem registrado, porque pode conter senha de Wi-Fi.
final class AppleQrReadabilityChecker implements QrReadabilityChecker {
  AppleQrReadabilityChecker({
    QrReaderApi? api,
    this.timeout = const Duration(seconds: 10),
  }) : _api = api ?? QrReaderApi();

  final QrReaderApi _api;
  final Duration timeout;

  @override
  Future<Result<bool>> check({
    required ExportedFile image,
    required String expectedText,
  }) async {
    if (image.format != QrExportFormat.png) {
      return const Err(ReadabilityUnavailable());
    }
    try {
      final found = await _api.readQrCodes(image.path).timeout(timeout);
      // `==` do Dart compara unidade por unidade. O do Swift trataria como
      // iguais textos com acentos compostos de formas diferentes.
      return Ok(found.contains(expectedText));
    } on Exception {
      return const Err(ReadabilityUnavailable());
    }
  }
}
