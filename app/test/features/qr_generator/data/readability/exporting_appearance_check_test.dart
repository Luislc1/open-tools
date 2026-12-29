import 'dart:io';

import 'package:app/core/result.dart';
import 'package:app/features/qr_generator/data/encoding/qr_package_encoder.dart';
import 'package:app/features/qr_generator/data/export/qr_file_exporter.dart';
import 'package:app/features/qr_generator/data/readability/exporting_appearance_check.dart';
import 'package:app/features/qr_generator/domain/qr_content.dart';
import 'package:app/features/qr_generator/domain/qr_exporter.dart';
import 'package:app/features/qr_generator/domain/qr_matrix.dart';
import 'package:app/features/qr_generator/domain/qr_readability_checker.dart';
import 'package:app/features/qr_generator/domain/qr_style.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import '../../support/results.dart';
import '../export/support.dart';

/// Grava um arquivo de verdade, para conferir que ele é apagado.
class _FileExporter extends FakeQrExporter {
  _FileExporter(this.directory);

  final Directory directory;

  @override
  Future<Result<ExportedFile>> export({
    required QrMatrix matrix,
    required QrStyle style,
    required QrExportFormat format,
    required int width,
  }) async {
    requests.add((matrix: matrix, style: style, format: format, width: width));
    if (failure != null) return Err(failure!);
    final file = File('${directory.path}/qrcode-teste.png')
      ..writeAsBytesSync([1]);
    return Ok(ExportedFile(path: file.path, format: format));
  }
}

class _ThrowingChecker implements QrReadabilityChecker {
  @override
  Future<Result<bool>> check({
    required ExportedFile image,
    required String expectedText,
  }) => throw StateError('falha de teste');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory directory;
  late _FileExporter exporter;
  late FakeQrReadabilityChecker checker;
  setUp(() {
    directory = Directory.systemTemp.createTempSync('conferencia-');
    exporter = _FileExporter(directory);
    checker = FakeQrReadabilityChecker();
  });
  tearDown(() => directory.deleteSync(recursive: true));

  Future<Result<bool>> run([QrReadabilityChecker? other]) =>
      ExportingAppearanceCheck(exporter, other ?? checker).check(
        matrix: fakeMatrix(),
        style: const QrStyle(),
        expectedText: 'texto fictício',
      );

  test('exporta um PNG, confere o texto e apaga o arquivo', () async {
    expect(ok(await run()), isTrue);
    checker.readable = false;
    expect(ok(await run()), isFalse);

    expect(checker.expectedTexts, ['texto fictício', 'texto fictício']);
    expect(exporter.requests.first.format, QrExportFormat.png);
    expect(exporter.requests.first.width, ExportingAppearanceCheck.width);
    expect(directory.listSync(), isEmpty);
  });

  test('conferência indisponível também apaga o arquivo', () async {
    checker.failure = const ReadabilityUnavailable();

    final result = await run();

    expect((result as Err<bool>).failure, isA<ReadabilityUnavailable>());
    expect(directory.listSync(), isEmpty);
  });

  test('um erro inesperado não deixa o arquivo para trás', () async {
    await expectLater(run(_ThrowingChecker()), throwsStateError);

    expect(directory.listSync(), isEmpty);
  });

  test('com o exportador de verdade e logo, nada sobra na pasta', () async {
    final encoded = ok(
      QrPackageEncoder().encode(ok(TextContent.create('texto fictício'))),
    );
    final logo = ok(QrLogo.create(pngLogo(64, 32, (_, _) => 0x202020FF)));

    final result =
        await ExportingAppearanceCheck(
          QrFileExporter(directory: () async => directory),
          checker,
        ).check(
          matrix: encoded,
          style: QrStyle(logo: logo),
          expectedText: 'texto fictício',
        );

    expect(ok(result), isTrue);
    expect(directory.listSync(), isEmpty);
  });

  test('sem arquivo exportado, a conferência fica indisponível', () async {
    exporter.failure = const ExportOutOfSpace();

    final result = await run();

    expect((result as Err<bool>).failure, isA<ReadabilityUnavailable>());
    expect(checker.expectedTexts, isEmpty);
  });
}
