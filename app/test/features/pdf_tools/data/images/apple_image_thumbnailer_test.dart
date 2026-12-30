import 'dart:async';

import 'package:app/core/result.dart';
import 'package:app/features/pdf_tools/data/images/apple_image_thumbnailer.dart';
import 'package:app/features/pdf_tools/data/reader/pdf.g.dart';
import 'package:app/features/pdf_tools/domain/image_thumbnailer.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

final class _FakeApi extends PdfImageApi {
  final asked = <(int, String, int)>[];
  final cancelled = <int>[];
  Completer<void>? gate;
  Object? error;

  @override
  Future<Uint8List> thumbnail(int request, String path, int maxSide) async {
    asked.add((request, path, maxSide));
    await gate?.future;
    if (error case final error?) throw error;
    return Uint8List.fromList([1, 2]);
  }

  @override
  Future<void> cancelThumbnail(int request) async => cancelled.add(request);
}

void main() {
  late _FakeApi api;
  late AppleImageThumbnailer thumbnailer;
  setUp(() {
    api = _FakeApi();
    thumbnailer = AppleImageThumbnailer(api: api);
  });

  final image = PdfImage(
    file: fakeFile('ferias.heic'),
    pixelWidth: 40,
    pixelHeight: 20,
  );
  Object failure(Result<Uint8List> result) =>
      (result as Err<Uint8List>).failure;

  test('pede pelo caminho, com o lado limitado e um número por vez', () async {
    final first = await thumbnailer.thumbnail(image, maxSide: 176);
    await thumbnailer.thumbnail(image, maxSide: 9000);

    expect((first as Ok<Uint8List>).value, [1, 2]);
    expect(api.asked.first.$2, image.file.path);
    expect([for (final ask in api.asked) ask.$3], [176, 2048]);
    expect(api.asked.last.$1, greaterThan(api.asked.first.$1));
  });

  test('lado menor que um é erro de programação', () {
    expect(() => thumbnailer.thumbnail(image, maxSide: 0), throwsRangeError);
  });

  test('converte os erros do lado nativo', () async {
    for (final (code, reason) in [
      ('unreadable', UnsupportedImageReason.unreadable),
      ('unsupported-format', UnsupportedImageReason.unsupportedFormat),
      ('too-large', UnsupportedImageReason.tooLarge),
    ]) {
      api.error = PlatformException(code: code);

      expect(
        failure(await thumbnailer.thumbnail(image, maxSide: 10)),
        isA<PdfUnsupportedImage>().having((f) => f.reason, 'reason', reason),
      );
    }
    api.error = PlatformException(code: 'out-of-memory');
    expect(
      failure(await thumbnailer.thumbnail(image, maxSide: 10)),
      isA<PdfOutOfMemory>(),
    );
    for (final error in [PlatformException(code: 'failed'), StateError('x')]) {
      api.error = error;
      expect(
        failure(await thumbnailer.thumbnail(image, maxSide: 10)),
        isA<PdfOperationFailed>(),
      );
    }
  });

  test('cancelado antes, nada é pedido', () async {
    final result = await thumbnailer.thumbnail(
      image,
      maxSide: 10,
      cancellation: PdfCancellation()..cancel(),
    );

    expect(failure(result), isA<PdfCancelled>());
    expect(api.asked, isEmpty);
  });

  test('cancelado no meio, avisa o lado nativo e não entrega', () async {
    api.gate = Completer<void>();
    final cancellation = PdfCancellation();
    final result = thumbnailer.thumbnail(
      image,
      maxSide: 10,
      cancellation: cancellation,
    );
    cancellation.cancel();
    await Future<void>.delayed(Duration.zero);
    expect(api.cancelled, [api.asked.single.$1]);
    api.gate!.complete();

    expect(failure(await result), isA<PdfCancelled>());
  });

  test('cancelar depois da resposta não chama o lado nativo', () async {
    final cancellation = PdfCancellation();
    await thumbnailer.thumbnail(image, maxSide: 10, cancellation: cancellation);
    cancellation.cancel();
    await Future<void>.delayed(Duration.zero);

    expect(api.cancelled, isEmpty);
  });
}
