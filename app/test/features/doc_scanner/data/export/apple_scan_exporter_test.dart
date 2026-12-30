import 'dart:async';
import 'dart:io';

import 'package:app/core/files/temporary_files.dart';
import 'package:app/features/doc_scanner/data/camera/apple_document_camera.dart';
import 'package:app/features/doc_scanner/data/export/apple_scan_exporter.dart';
import 'package:app/features/doc_scanner/data/export/scan_page_layout.dart';
import 'package:app/features/doc_scanner/data/scanner.g.dart';
import 'package:app/features/doc_scanner/domain/scan_export.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/results.dart';

/// A ponte com o Swift, sem o iOS. Grava arquivos de verdade, para o teste ver
/// o que sobra.
class _FakeApi implements ScanExportApi {
  final calls = <String>[];
  final placements = <PagePlacement>[];
  final files = <String>[];

  /// O passo que falha, como `renderPage 2`, e o código.
  String? failAt;
  String code = 'failed';

  /// Chamado antes de cada passo responder.
  FutureOr<void> Function(String step)? onStep;

  late String _folder;
  late String _prefix;
  var _pdf = false;
  var _pages = 0;

  Future<void> _step(String step) async {
    calls.add(step);
    await onStep?.call(step);
    if (step == failAt) throw PlatformException(code: code);
  }

  String _write(String name) {
    final file = File('$_folder/$_prefix$name')..writeAsStringSync('x');
    files.add(file.path);
    return file.path;
  }

  @override
  Future<void> begin(int job, String folder, String prefix, bool pdf) async {
    _folder = folder;
    _prefix = prefix;
    _pdf = pdf;
    await _step('begin');
    if (pdf) _write('documento.pdf');
  }

  @override
  Future<RenderedPage> renderPage(
    int job,
    PageRecipe page,
    int spareBytes,
  ) async {
    expect(spareBytes, AppleScanExporter.spaceMargin);
    await _step('renderPage ${++_pages}');
    if (!_pdf) _write('pagina_$_pages.jpg');
    return RenderedPage(width: 1000 * _pages, height: 1500);
  }

  @override
  Future<void> addToPdf(
    int job,
    PagePlacement placement,
    int spareBytes,
  ) async {
    await _step('addToPdf $_pages');
    placements.add(placement);
  }

  @override
  Future<List<String>> finish(int job) async {
    await _step('finish');
    return List.of(files);
  }

  @override
  Future<void> discard(int job) async {
    calls.add('discard');
    for (final path in files) {
      final file = File(path);
      if (file.existsSync()) file.deleteSync();
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A pasta temporária com o disco cheio.
class _FullDisk extends TemporaryFiles {
  _FullDisk() : super('doc_scanner', prefix: 'scan_');

  @override
  Future<String> newFilePath(String extension) async =>
      throw const FileSystemException('', '', OSError('', 28));
}

void main() {
  late Directory temporary;
  late _FakeApi api;
  late AppleScanExporter exporter;

  setUp(() {
    temporary = Directory.systemTemp.createTempSync('scanner_export_test');
    api = _FakeApi();
    exporter = AppleScanExporter(
      files: scanTemporaryFiles(temporary: temporary),
      api: api,
    );
  });

  tearDown(() => temporary.deleteSync(recursive: true));

  ScanExportRequest request({
    ScanFormat format = ScanFormat.pdf,
    ScanPageSize pageSize = ScanPageSize.a4,
  }) => ScanExportRequest(
    ok(
      const ScanSession().add(const [
        ScanInput('/ficticio/scan_a.jpg'),
        ScanInput('/ficticio/scan_b.jpg'),
      ]),
    ),
    format: format,
    pageSize: pageSize,
    date: DateTime(2026, 12, 30),
  );

  List<FileSystemEntity> left() =>
      Directory('${temporary.path}/doc_scanner').listSync();

  String describe(ScanProgress progress) => switch (progress) {
    ScanProcessing(:final completed, :final total) => '$completed/$total',
    ScanSaving() => 'gravando',
  };

  test('PDF: uma página por vez, na ordem, e o nome sugerido', () async {
    final progress = <String>[];

    final outputs = ok(
      await exporter.export(
        request(),
        onProgress: (value) => progress.add(describe(value)),
      ),
    );

    expect(api.calls, [
      'begin',
      'renderPage 1',
      'addToPdf 1',
      'renderPage 2',
      'addToPdf 2',
      'finish',
    ]);
    expect(progress, ['0/2', '1/2', '2/2', 'gravando']);
    expect(outputs.single.name, 'documento-30-12-2026.pdf');
    expect(outputs.single.path, api.files.single);
    expect(File(outputs.single.path).existsSync(), isTrue);
    // A segunda imagem, mais larga que alta, deita a folha.
    expect(api.placements.map((p) => p.pageWidth), [a4ShortSide, a4LongSide]);
  });

  test('PDF no tamanho da imagem', () async {
    ok(await exporter.export(request(pageSize: ScanPageSize.image)));

    expect(api.placements.map((p) => (p.pageWidth, p.pageHeight)), [
      (1000, 1500),
      (2000, 1500),
    ]);
  });

  test('JPEG: um arquivo por página, sem montar PDF', () async {
    final outputs = ok(await exporter.export(request(format: ScanFormat.jpeg)));

    expect(api.calls, ['begin', 'renderPage 1', 'renderPage 2', 'finish']);
    expect(outputs.map((o) => o.name), [
      'documento-30-12-2026-01.jpg',
      'documento-30-12-2026-02.jpg',
    ]);
    expect(outputs.map((o) => o.path), api.files);
  });

  for (final (name, failure) in [
    ('out-of-space', isA<ScanOutOfSpace>()),
    ('out-of-memory', isA<ScanOutOfMemory>()),
    ('failed', isA<ScanOperationFailed>()),
    ('busy', isA<ScanOperationFailed>()),
  ]) {
    test('o código $name vira falha e nada fica', () async {
      api
        ..failAt = 'renderPage 2'
        ..code = name;

      expect(err(await exporter.export(request())), failure);
      expect(api.calls.last, 'discard');
      expect(left(), isEmpty);
    });
  }

  test('foto que não abre diz o número da página', () async {
    api
      ..failAt = 'renderPage 2'
      ..code = 'unreadable';

    final failure = err(
      await exporter.export(request(format: ScanFormat.jpeg)),
    ) as ScanImageRejected;

    expect(failure.problem, ScanImageProblem.unreadable);
    expect(failure.pageNumber, 2);
    expect(left(), isEmpty);
  });

  test('disco cheio ao preparar a pasta', () async {
    final full = AppleScanExporter(files: _FullDisk(), api: api);

    expect(err(await full.export(request())), isA<ScanOutOfSpace>());
    expect(api.calls, isEmpty);
  });

  test('cancelado antes, nada é processado', () async {
    final progress = <ScanProgress>[];

    final result = await exporter.export(
      request(),
      onProgress: progress.add,
      cancellation: ScanCancellation()..cancel(),
    );

    expect(err(result), isA<ScanCancelled>());
    expect(api.calls, isEmpty);
    expect(progress, isEmpty);
  });

  for (final step in ['begin', 'renderPage 1', 'addToPdf 1', 'renderPage 2']) {
    test('cancelar em $step para ali e apaga tudo', () async {
      final cancellation = ScanCancellation();
      api.onStep = (current) {
        if (current == step) cancellation.cancel();
      };

      final result = await exporter.export(
        request(),
        cancellation: cancellation,
      );

      expect(err(result), isA<ScanCancelled>());
      expect(api.calls[api.calls.length - 2], step);
      expect(api.calls.last, 'discard');
      expect(left(), isEmpty);
    });
  }

  test('depois de cancelar, nenhum andamento é avisado', () async {
    final cancellation = ScanCancellation();
    final progress = <String>[];
    api.onStep = (step) {
      if (step == 'renderPage 1') cancellation.cancel();
    };

    // Em JPEG, nada separa a página pronta do aviso dela.
    await exporter.export(
      request(format: ScanFormat.jpeg),
      onProgress: (value) => progress.add(describe(value)),
      cancellation: cancellation,
    );

    expect(progress, ['0/2']);
  });

  test('cancelar durante a gravação final apaga o que foi gravado', () async {
    final cancellation = ScanCancellation();
    final progress = <String>[];
    api.onStep = (step) {
      if (step == 'finish') cancellation.cancel();
    };

    final result = await exporter.export(
      request(format: ScanFormat.jpeg),
      onProgress: (value) => progress.add(describe(value)),
      cancellation: cancellation,
    );

    expect(err(result), isA<ScanCancelled>());
    expect(progress.last, 'gravando');
    // O trabalho já tinha terminado: quem apaga é o Dart.
    expect(api.calls.last, 'finish');
    expect(left(), isEmpty);
  });
}
