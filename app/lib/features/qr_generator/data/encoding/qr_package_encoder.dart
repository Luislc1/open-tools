import 'dart:convert';

import 'package:qr/qr.dart';

import '../../../../core/result.dart';
import '../../domain/qr_content.dart';
import '../../domain/qr_encoder.dart';
import '../../domain/qr_matrix.dart';

/// [QrEncoder] com o pacote `qr`, na menor versão em que o texto couber.
///
/// Texto só com dígitos, ou só com o alfabeto alfanumérico do padrão, usa o
/// modo compacto. O resto vai como bytes UTF-8, **sem cabeçalho ECI**: o
/// `QrPayload.fromString` do pacote o acrescenta em textos fora do Latin-1, e
/// nós não o usamos.
final class QrPackageEncoder implements QrEncoder {
  const QrPackageEncoder();

  /// Máximo de caracteres da versão 40 com correção alta, no modo mais compacto
  /// (só dígitos). Um texto maior que isso não cabe em modo nenhum.
  static const _longestPossible = 3057;

  static final _numeric = RegExp(r'^[0-9]+$');
  static final _alphanumeric = RegExp(r'^[0-9A-Z $%*+\-./:]+$');

  @override
  Result<QrMatrix> encode(QrContent content) {
    final text = content.payload;
    // Antes de converter ou varrer, para um texto enorme não custar nada.
    if (text.length > _longestPossible) return const Err(QrCapacityExceeded());

    final payload = QrPayload();
    if (_numeric.hasMatch(text)) {
      payload.addNumeric(text);
    } else if (_alphanumeric.hasMatch(text)) {
      payload.addAlphaNumeric(text);
    } else {
      payload.addTypedData(utf8.encode(text));
    }

    final QrCode code;
    try {
      code = QrCode(
        payload: payload,
        errorCorrectLevel: QrErrorCorrectLevel.high,
      );
    } on InputTooLongException {
      return const Err(QrCapacityExceeded());
    }
    final image = QrImage(code);
    final size = image.moduleCount;
    return Ok(
      QrMatrix(
        size: size,
        modules: [
          for (var row = 0; row < size; row++)
            for (var column = 0; column < size; column++)
              image.isDark(row, column),
        ],
      ),
    );
  }
}
