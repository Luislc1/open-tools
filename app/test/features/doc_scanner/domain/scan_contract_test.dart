/// Os contratos das interfaces, conferidos nas implementações falsas que as
/// próximas tasks vão usar.
library;

import 'dart:async';

import 'package:app/core/result.dart';
import 'package:app/features/doc_scanner/domain/page_processor.dart';
import 'package:app/features/doc_scanner/domain/scan_export.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';
import '../support/results.dart';

void main() {
  test('cancelar avisa uma vez e não volta atrás', () async {
    final cancellation = ScanCancellation();
    var notices = 0;
    unawaited(cancellation.whenCancelled.then((_) => notices++));
    expect(cancellation.isCancelled, isFalse);

    cancellation.cancel();
    cancellation.cancel();
    await cancellation.whenCancelled;

    expect(cancellation.isCancelled, isTrue);
    expect(notices, 1);
  });

  test('o andamento vai de 0 a 1', () {
    expect(const ScanProcessing(completed: 0, total: 4).fraction, 0);
    expect(const ScanProcessing(completed: 4, total: 4).fraction, 1);
  });

  test('o tamanho da foto respeita o teto de 100 MP', () {
    expect(ScanImageSize(width: 10000, height: 10000).width, 10000);
    expect(
      () => ScanImageSize(width: 10001, height: 10000),
      throwsArgumentError,
    );
    expect(() => ScanImageSize(width: 0, height: 1), throwsArgumentError);
    expect(() => ScanImageSize(width: 1, height: 0), throwsArgumentError);
  });

  test('lados enormes não passam pelo teto estourando o int', () {
    for (final (width, height) in const [
      (1 << 32, 1 << 32),
      (4294967295, 4294967295),
      (1 << 32, 1),
      (1, 1 << 32),
    ]) {
      expect(
        () => ScanImageSize(width: width, height: height),
        throwsArgumentError,
        reason: '$width x $height',
      );
    }
  });

  test('a prévia aceita de 1 a 2048 de maior lado', () async {
    final processor = FakePageProcessor();
    const page = ScanPage(id: 1, path: '/temporario/a.jpg');

    ok(await processor.preview(page, maxSide: 1));
    ok(await processor.preview(page, maxSide: 2048));
    for (final side in [0, 2049]) {
      expect(
        () => processor.preview(page, maxSide: side),
        throwsRangeError,
        reason: '$side',
      );
    }
  });

  test('nenhum toString leva caminho ou nome para o log', () {
    const path = '/temporario/a.jpg';
    const values = <Object>[
      ScanPage(id: 1, path: path),
      ScanInput(path),
      ScanOutput(path: path, name: 'documento.pdf'),
      ScanCameraUnavailable(),
      ScanPermissionDenied(),
      ScanCancelled(),
      ScanImageRejected(ScanImageProblem.unreadable, pageNumber: 2),
      ScanOutOfSpace(),
      ScanOutOfMemory(),
      ScanOperationFailed(),
      InvalidCorners(CornerProblem.tooSmall),
      ScanPageLimitReached(maxPages: ScanSession.maxPages),
    ];
    for (final value in values) {
      expect('$value', startsWith("Instance of '"));
    }
  });

  test('desistir da câmera devolve lista vazia, e a falha é tipada', () async {
    final camera = FakeDocumentCamera()..paths = [];
    expect(ok(await camera.scan()), isEmpty);

    camera.failure = const ScanCameraUnavailable();
    expect(err(await camera.scan()), isA<ScanCameraUnavailable>());
  });

  test('a prévia cancelada não é entregue', () async {
    final processor = FakePageProcessor()..gate = Completer();
    final cancellation = ScanCancellation();
    final result = processor.preview(
      const ScanPage(id: 1, path: '/temporario/a.jpg'),
      maxSide: 200,
      cancellation: cancellation,
    );

    cancellation.cancel();
    processor.gate!.complete();

    expect(err(await result), isA<ScanCancelled>());
  });

  group('exportação', () {
    late FakeScanExporter exporter;
    late ScanCancellation cancellation;
    late List<ScanProgress> events;
    late ScanExportRequest request;

    setUp(() {
      exporter = FakeScanExporter();
      cancellation = ScanCancellation();
      events = [];
      request = ScanExportRequest(
        ok(const ScanSession().add(const [ScanInput('/temporario/a.jpg')])),
        format: ScanFormat.pdf,
        date: DateTime(2030),
      );
    });

    Future<Result<List<ScanOutput>>> export() => exporter.export(
      request,
      onProgress: events.add,
      cancellation: cancellation,
    );

    test('avisa a gravação final por último', () async {
      final outputs = ok(await export());

      expect(outputs.single.name, 'documento-01-01-2030.pdf');
      expect(events.last, isA<ScanSaving>());
      expect(events.whereType<ScanSaving>(), hasLength(1));
      expect(exporter.files, hasLength(1));
    });

    test('cancelada antes, não processa', () async {
      cancellation.cancel();

      expect(err(await export()), isA<ScanCancelled>());
      expect(events, isEmpty);
    });

    test('cancelada durante a preparação, não grava', () async {
      exporter.gate = Completer();
      final result = export();
      cancellation.cancel();
      exporter.gate!.complete();

      expect(err(await result), isA<ScanCancelled>());
      expect(events.whereType<ScanSaving>(), isEmpty);
      expect(exporter.files, isEmpty);
    });

    test('cancelada na gravação final, espera e descarta', () async {
      exporter.savingGate = Completer();
      var done = false;
      final result = export().whenComplete(() => done = true);
      await pumpEventQueue();
      expect(events.last, isA<ScanSaving>());

      cancellation.cancel();
      await pumpEventQueue();
      expect(done, isFalse);

      exporter.savingGate!.complete();
      expect(err(await result), isA<ScanCancelled>());
      expect(exporter.files, isEmpty);
    });
  });
}
