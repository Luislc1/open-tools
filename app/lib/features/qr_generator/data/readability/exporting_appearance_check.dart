import 'dart:io';

import '../../../../core/result.dart';
import '../../domain/qr_appearance_check.dart';
import '../../domain/qr_exporter.dart';
import '../../domain/qr_matrix.dart';
import '../../domain/qr_readability_checker.dart';
import '../../domain/qr_style.dart';

/// [QrAppearanceCheck] que exporta um PNG temporário, confere com o
/// [QrReadabilityChecker] e apaga o arquivo.
final class ExportingAppearanceCheck implements QrAppearanceCheck {
  ExportingAppearanceCheck(this._exporter, this._checker);

  /// Lado do PNG conferido.
  static const width = 1024;

  final QrExporter _exporter;
  final QrReadabilityChecker _checker;

  @override
  Future<Result<bool>> check({
    required QrMatrix matrix,
    required QrStyle style,
    required String expectedText,
  }) async {
    final exported = await _exporter.export(
      matrix: matrix,
      style: style,
      format: QrExportFormat.png,
      width: width,
    );
    if (exported is! Ok<ExportedFile>) {
      return const Err(ReadabilityUnavailable());
    }
    try {
      return await _checker.check(
        image: exported.value,
        expectedText: expectedText,
      );
    } finally {
      try {
        await File(exported.value.path).delete();
      } on FileSystemException {
        // A limpeza do exportador, na abertura do app, pega o que sobrar.
      }
    }
  }
}
