import 'dart:async';
import 'dart:io';

import 'package:app/features/doc_scanner/data/camera/apple_document_camera.dart';
import 'package:app/features/doc_scanner/data/processing/apple_page_processor.dart';
import 'package:app/features/doc_scanner/data/scanner.g.dart';
import 'package:app/features/doc_scanner/domain/page_processor.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/results.dart';

/// A ponte com o Swift, sem o iOS.
class _FakeApi implements ScanPageApi {
  PageHeader header = PageHeader(width: 1200, height: 1600);
  List<double> corners = const [];
  PlatformException? error;
  Completer<void>? gate;
  final previews = <({int request, PageRecipe page, int maxSide})>[];
  final detections = <int>[];
  final cancelled = <int>[];

  Future<T> _answer<T>(T value) async {
    await gate?.future;
    final error = this.error;
    if (error != null) throw error;
    return value;
  }

  @override
  Future<PageHeader> inspect(String path) => _answer(header);

  @override
  Future<List<double>> detectCorners(int request, String path) {
    detections.add(request);
    return _answer(corners);
  }

  @override
  Future<Uint8List> preview(int request, PageRecipe page, int maxSide) {
    previews.add((request: request, page: page, maxSide: maxSide));
    return _answer(Uint8List.fromList([7]));
  }

  @override
  Future<void> cancel(int request) async => cancelled.add(request);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late Directory temporary;
  late _FakeApi api;
  late ApplePageProcessor processor;

  setUp(() {
    temporary = Directory.systemTemp.createTempSync('scanner_pages_test');
    api = _FakeApi();
    processor = ApplePageProcessor(
      files: scanTemporaryFiles(temporary: temporary),
      api: api,
    );
  });

  tearDown(() => temporary.deleteSync(recursive: true));

  const page = ScanPage(id: 1, path: '/ficticio/scan_1.jpg');
  PlatformException code(String code) => PlatformException(code: code);

  group('inspect', () {
    test('devolve o tamanho', () async {
      final size = ok(await processor.inspect(page.path));

      expect((size.width, size.height), (1200, 1600));
    });

    test('recusa acima de 100 MP, inclusive lados que estourariam', () async {
      for (final (width, height) in [
        (10001, 10000),
        (1 << 62, 4),
        (4, 1 << 62),
      ]) {
        api.header = PageHeader(width: width, height: height);

        final failure = err(await processor.inspect(page.path));

        expect(
          (failure as ScanImageRejected).problem,
          ScanImageProblem.tooLarge,
        );
      }
    });

    test('aceita exatamente 100 MP', () async {
      api.header = PageHeader(width: 10000, height: 10000);

      expect(ok(await processor.inspect(page.path)).width, 10000);
    });

    test('sem tamanho, a foto não abre', () async {
      api.header = PageHeader(width: 0, height: 10);

      final failure = err(await processor.inspect(page.path));

      expect(
        (failure as ScanImageRejected).problem,
        ScanImageProblem.unreadable,
      );
    });
  });

  for (final (name, failure) in [
    ('unreadable', isA<ScanImageRejected>()),
    ('unsupported-format', isA<ScanImageRejected>()),
    ('too-large', isA<ScanImageRejected>()),
    ('out-of-memory', isA<ScanOutOfMemory>()),
    ('cancelled', isA<ScanCancelled>()),
    ('failed', isA<ScanOperationFailed>()),
    ('channel-error', isA<ScanOperationFailed>()),
  ]) {
    test('o código $name vira falha tipada', () async {
      api.error = code(name);

      expect(err(await processor.inspect(page.path)), failure);
      expect(err(await processor.detectCorners(page.path)), failure);
      expect(err(await processor.preview(page, maxSide: 100)), failure);
    });
  }

  test('os cantos saem na origem de cima, e sem folha é a inteira', () async {
    api.corners = [0.2, 0.9, 0.8, 0.8, 0.9, 0.1, 0.1, 0.2];

    final corners = ok(await processor.detectCorners(page.path));

    expect(corners.topLeft.x, 0.2);
    expect(corners.topLeft.y, closeTo(0.1, 1e-9));
    expect(corners.bottomRight.x, 0.9);
    api.corners = const [];
    expect(ok(await processor.detectCorners(page.path)), ScanCorners.full);
  });

  test('a prévia manda o recorte, o giro e o filtro', () async {
    const edited = ScanPage(
      id: 2,
      path: '/ficticio/scan_2.jpg',
      quarterTurns: 3,
      filter: ScanFilter.blackAndWhite,
    );

    expect(ok(await processor.preview(edited, maxSide: 2048)), [7]);

    final sent = api.previews.single;
    expect(sent.maxSide, 2048);
    expect(sent.page.path, edited.path);
    expect(sent.page.corners, [0, 0, 1, 0, 1, 1, 0, 1]);
    expect(sent.page.quarterTurns, 3);
    expect(sent.page.filter, PageFilter.blackAndWhite);
  });

  test('cada filtro chega à ponte com o mesmo nome', () async {
    for (final filter in ScanFilter.values) {
      await processor.preview(
        ScanPage(id: 1, path: page.path, filter: filter),
        maxSide: 100,
      );
    }

    expect(
      [for (final sent in api.previews) sent.page.filter.name],
      [for (final filter in ScanFilter.values) filter.name],
    );
  });

  test('lado de prévia fora da faixa é erro de programação', () {
    for (final side in [0, 2049]) {
      expect(() => processor.preview(page, maxSide: side), throwsRangeError);
    }
    expect(api.previews, isEmpty);
  });

  test('cancelado antes, nada é pedido', () async {
    final cancellation = ScanCancellation()..cancel();

    expect(
      err(await processor.detectCorners(page.path, cancellation: cancellation)),
      isA<ScanCancelled>(),
    );
    expect(
      err(
        await processor.preview(page, maxSide: 100, cancellation: cancellation),
      ),
      isA<ScanCancelled>(),
    );
    expect(api.detections, isEmpty);
    expect(api.previews, isEmpty);
  });

  test('cancelar no meio avisa o lado nativo com o id do pedido', () async {
    api.gate = Completer();
    final cancellation = ScanCancellation();

    final result = processor.preview(
      page,
      maxSide: 100,
      cancellation: cancellation,
    );
    cancellation.cancel();
    await pumpEventQueue();
    expect(api.cancelled, [api.previews.single.request]);
    api.gate!.complete();

    expect(err(await result), isA<ScanCancelled>());
  });

  test('cancelar depois da resposta não avisa ninguém', () async {
    final cancellation = ScanCancellation();
    ok(await processor.detectCorners(page.path, cancellation: cancellation));

    cancellation.cancel();
    await pumpEventQueue();

    expect(api.cancelled, isEmpty);
  });

  test('discard só apaga o que está na pasta do digitalizador', () async {
    final files = scanTemporaryFiles(temporary: temporary);
    final own = File(await files.newFilePath('jpg'))..writeAsStringSync('x');
    final outside = File('${temporary.path}/scan_fora.jpg')
      ..writeAsStringSync('x');
    final escaped = '${own.parent.path}/../scan_fora.jpg';

    await processor.discard([own.path, outside.path, escaped]);

    expect(own.existsSync(), isFalse);
    expect(outside.existsSync(), isTrue);
  });
}
