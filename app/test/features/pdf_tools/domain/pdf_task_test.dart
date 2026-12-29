import 'dart:async';

import 'package:app/core/result.dart';
import 'package:app/features/pdf_tools/domain/image_pdf_builder.dart';
import 'package:app/features/pdf_tools/domain/pdf_writer.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';
import '../support/results.dart';

/// O contrato de `pdf_task.dart`, conferido no motor falso das próximas tasks.
void main() {
  test('cancelar avisa uma vez e não volta atrás', () async {
    final cancellation = PdfCancellation();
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
    expect(const PdfProcessing(completed: 0, total: 4).fraction, 0);
    expect(const PdfProcessing(completed: 3, total: 4).fraction, 0.75);
    expect(const PdfProcessing(completed: 4, total: 4).fraction, 1);
  });

  test('o motor falso limpa o nome e põe a extensão', () async {
    final source = fakeSource();
    final writer = FakePdfWriter();
    final builder = FakeImagePdfBuilder();
    final image = ok(await builder.inspect(fakeFile('foto.jpg')));

    final outputs = [
      ok(await writer.merge([source, source], name: 'a/b')),
      ok(await writer.organize(source, PagePlan(5), name: 'a:b')),
      ok(
        await builder.build([
          ImagePageLayout.of(image, ImagePageSize.a4),
        ], name: 'a\\b'),
      ),
    ];

    expect(outputs.map((o) => o.name), everyElement('a_b.pdf'));
  });

  test('o motor falso recusa o que passa dos tetos', () async {
    final reader = FakePdfReader()..pageCount = 5001;
    final builder = FakeImagePdfBuilder()
      ..pixelWidth = 10001
      ..pixelHeight = 10000;

    expect(err(await reader.read(fakeFile())), isA<PdfTooManyPages>());
    final refused = err(await builder.inspect(fakeFile()));
    expect(
      (refused as PdfUnsupportedImage).reason,
      UnsupportedImageReason.tooLarge,
    );
  });

  test('a recusa de uma imagem leva o nome e o motivo', () async {
    final builder = FakeImagePdfBuilder();
    for (final reason in UnsupportedImageReason.values) {
      builder.unsupported['${reason.name}.jpg'] = reason;
      final refused = err(
        await builder.inspect(fakeFile('${reason.name}.jpg')),
      );
      expect(refused, isA<PdfUnsupportedImage>());
      expect((refused as PdfUnsupportedImage).name, '${reason.name}.jpg');
      expect(refused.reason, reason);
    }
  });

  test('a inspeção falsa espera o gate e devolve a falha', () async {
    final builder = FakeImagePdfBuilder()
      ..gate = Completer()
      ..failure = const PdfOutOfMemory();
    var done = false;
    final result = builder.inspect(fakeFile()).whenComplete(() => done = true);
    await pumpEventQueue();
    expect(done, isFalse);

    builder.gate!.complete();
    expect(err(await result), isA<PdfOutOfMemory>());
  });

  group('motor falso', () {
    late FakePdfWriter writer;
    late PdfCancellation cancellation;
    late List<PdfProgress> events;

    setUp(() {
      writer = FakePdfWriter();
      cancellation = PdfCancellation();
      events = [];
    });

    Future<Result<List<PdfOutput>>> split() => writer.split(
      fakeSource(pageCount: 2),
      SplitPlan.everyPage(2),
      name: 'parte',
      onProgress: events.add,
      cancellation: cancellation,
    );

    test('avisa a gravação final por último', () async {
      final outputs = ok(await split());

      expect(outputs.map((o) => o.name), ['parte-01.pdf', 'parte-02.pdf']);
      expect(events.last, isA<PdfSaving>());
      expect(events.whereType<PdfSaving>(), hasLength(1));
      expect(writer.files, hasLength(2));
    });

    test('cancelado antes, não processa', () async {
      cancellation.cancel();

      expect(err(await split()), isA<PdfCancelled>());
      expect(events, isEmpty);
    });

    test('cancelado durante a preparação, não grava', () async {
      writer.gate = Completer();
      final result = split();
      cancellation.cancel();
      writer.gate!.complete();

      expect(err(await result), isA<PdfCancelled>());
      expect(events.whereType<PdfSaving>(), isEmpty);
      expect(writer.files, isEmpty);
    });

    test('cancelado na gravação final, espera e descarta', () async {
      writer.savingGate = Completer();
      var done = false;
      final result = split().whenComplete(() => done = true);
      await pumpEventQueue();
      expect(events.last, isA<PdfSaving>());

      cancellation.cancel();
      await pumpEventQueue();
      expect(done, isFalse);

      writer.savingGate!.complete();
      expect(err(await result), isA<PdfCancelled>());
      expect(writer.files, isEmpty);
    });
  });
}
