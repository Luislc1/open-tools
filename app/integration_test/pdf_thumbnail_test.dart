import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/core/result.dart';
import 'package:app/features/pdf_tools/data/files/pdf_temporary_files.dart';
import 'package:app/features/pdf_tools/data/images/apple_image_thumbnailer.dart';
import 'package:app/features/pdf_tools/data/reader/pdf.g.dart';
import 'package:app/features/pdf_tools/domain/image_thumbnailer.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'pdf_image_fixtures.dart';

/// Precisa do simulador ou de um aparelho iOS. As imagens são geradas aqui, com
/// dados fictícios, numa pasta temporária apagada no fim.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const timeout = Timeout(Duration(minutes: 5));
  final thumbnailer = AppleImageThumbnailer();
  late Directory temporary;
  late PdfTemporaryFiles files;

  setUpAll(() async {
    temporary = await Directory.systemTemp.createTemp('pdf_thumbnail_');
    files = PdfTemporaryFiles(temporary: temporary);
  });

  tearDownAll(() => temporary.delete(recursive: true));

  /// Na pasta do PDF, sem extensão que ajude: o formato vem dos bytes.
  Future<String> copied(List<int> bytes) async {
    final path = await files.newFilePath('jpg');
    await File(path).writeAsBytes(bytes);
    return path;
  }

  /// O tamanho gravado não interessa aqui: quem o lê é o lado nativo.
  PdfImage at(String path) => PdfImage(
    file: PickedFile(path: path, name: 'exemplo.jpg'),
    pixelWidth: 1,
    pixelHeight: 1,
  );

  Future<Result<Uint8List>> ask(
    String path, {
    int maxSide = 100,
    PdfCancellation? cancellation,
  }) => thumbnailer.thumbnail(
    at(path),
    maxSide: maxSide,
    cancellation: cancellation,
  );

  Future<Uint8List> ok(String path, {int maxSide = 100}) async {
    final result = await ask(path, maxSide: maxSide);
    if (result case Err(:final failure)) fail('falhou: $failure');
    return (result as Ok<Uint8List>).value;
  }

  /// Os quadrantes vistos (cima à esquerda e à direita, baixo à esquerda e à
  /// direita) e o tamanho, depois de conferir que não há dados da foto.
  Future<(String, int, int)> look(Uint8List jpeg) async {
    expect(jpeg.sublist(0, 3), [0xFF, 0xD8, 0xFF]);
    final text = latin1.decode(jpeg);
    for (final data in personalData) {
      expect(text.contains(data), isFalse, reason: data);
    }
    final codec = await ui.instantiateImageCodec(jpeg);
    final image = (await codec.getNextFrame()).image;
    final pixels = (await image.toByteData())!;
    final (width, height) = (image.width, image.height);
    image.dispose();
    codec.dispose();
    String color(double x, double y) {
      final at =
          ((y * (height - 1)).round() * width + (x * (width - 1)).round()) * 4;
      // Com folga para a compressão.
      final [r, g, b] = [
        for (var i = 0; i < 3; i++) pixels.getUint8(at + i) > 127,
      ];
      return switch ((r, g, b)) {
        (true, false, false) => 'R',
        (false, true, false) => 'G',
        (false, false, true) => 'B',
        (true, true, true) => 'W',
        _ => '?',
      };
    }

    return (
      color(.2, .2) + color(.8, .2) + color(.2, .8) + color(.8, .8),
      width,
      height,
    );
  }

  /// Como os quadrantes `RG/BW` são vistos com cada marca de orientação.
  const seen = {
    1: 'RGBW',
    2: 'GRWB',
    3: 'WBGR',
    4: 'BWRG',
    5: 'RBGW',
    6: 'BRWG',
    7: 'WGBR',
    8: 'GWRB',
  };

  testWidgets('aplica as 8 orientações, no lado pedido', (_) async {
    for (final MapEntry(key: orientation, value: quadrants) in seen.entries) {
      for (final bytes in [
        jpegPhoto(width: 640, height: 320, orientation: orientation).dirty,
        pngPhoto(width: 640, height: 320, orientation: orientation),
      ]) {
        final (colors, width, height) = await look(
          await ok(await copied(bytes)),
        );

        expect(colors, quadrants, reason: 'orientação $orientation');
        expect(
          (width, height),
          orientation >= 5 ? (50, 100) : (100, 50),
          reason: 'orientação $orientation',
        );
      }
    }
  }, timeout: timeout);

  testWidgets('HEIC sai em pé, e a original não muda', (_) async {
    final path = await copied(heicPhoto());

    final (colors, width, height) = await look(await ok(path, maxSide: 32));

    expect(colors, 'BRWG');
    expect((width, height), (16, 32));
    expect(await File(path).readAsBytes(), heicPhoto());
  }, timeout: timeout);

  testWidgets('imagem menor que o pedido não é ampliada', (_) async {
    final (_, width, height) = await look(
      await ok(await copied(jpegPhoto().dirty), maxSide: 500),
    );

    expect((width, height), (64, 32));
  }, timeout: timeout);

  testWidgets('reduz JPEG, PNG e HEIC de 96 milhões de pixels', (_) async {
    for (final (format, bytes) in [
      ('JPEG', () => jpegPhoto(width: 12000, height: 8000).dirty),
      ('PNG', largePng),
      ('HEIC', largeHeic),
    ]) {
      final path = await copied(bytes());

      // Duas de uma vez, como a lista pede.
      final both = await Future.wait([
        ok(path, maxSide: 176),
        ok(path, maxSide: 176),
      ]);

      final (colors, width, height) = await look(both.first);
      expect(colors, 'RGBW', reason: format);
      expect(width, 176, reason: format);
      // O ImageIO arredonda o outro lado como quer.
      expect(height, closeTo(117, 1), reason: format);
      await File(path).delete();
    }
  }, timeout: timeout);

  testWidgets('o que não abre ou não é aceito falha com o motivo', (_) async {
    Matcher refused(UnsupportedImageReason reason) =>
        isA<PdfUnsupportedImage>().having((f) => f.reason, 'reason', reason);
    final jpeg = jpegPhoto().clean;
    final png = pngPhoto();
    for (final (bytes, reason) in [
      (
        latin1.encode('GIF89a\x01\x00\x01\x00\x00\x00\x00;'),
        UnsupportedImageReason.unsupportedFormat,
      ),
      (losslessJpeg(), UnsupportedImageReason.unsupportedFormat),
      (<int>[], UnsupportedImageReason.unreadable),
      (jpeg.sublist(0, jpeg.length - 8), UnsupportedImageReason.unreadable),
      (png.sublist(0, png.length - 20), UnsupportedImageReason.unreadable),
      (hugePng(), UnsupportedImageReason.tooLarge),
    ]) {
      final result = await ask(await copied(bytes));

      expect((result as Err<Uint8List>).failure, refused(reason));
    }
  }, timeout: timeout);

  testWidgets('só abre o que está na pasta do PDF', (_) async {
    final outside = File('${temporary.path}/fora.jpg');
    await outside.writeAsBytes(jpegPhoto().dirty);
    final folder = File(await files.newFilePath('jpg')).parent.path;
    final link = Link(await files.newFilePath('jpg'));
    await link.create(outside.path);

    for (final path in [
      outside.path,
      '$folder/../fora.jpg',
      link.path,
      '$folder/nao-existe.jpg',
    ]) {
      expect(await ask(path), isA<Err<Uint8List>>(), reason: path);
    }
    expect(
      (await ask(outside.path) as Err<Uint8List>).failure,
      isA<PdfOperationFailed>(),
    );
  }, timeout: timeout);

  testWidgets('os pedidos cancelados não entregam e não travam a fila', (
    _,
  ) async {
    final path = await copied(largeHeic());
    final cancellation = PdfCancellation();
    final pending = [
      for (var i = 0; i < 6; i++) ask(path, cancellation: cancellation),
    ];
    cancellation.cancel();

    for (final result in await Future.wait(pending)) {
      expect((result as Err<Uint8List>).failure, isA<PdfCancelled>());
    }

    // No lado nativo, o pedido que espera a vez é cancelado, e cancelar o que
    // não está em andamento não marca o número.
    final api = PdfImageApi();
    final cancelled = throwsA(
      isA<PlatformException>().having((e) => e.code, 'code', 'cancelled'),
    );
    await api.cancelThumbnail(-1);
    await api.thumbnail(-1, path, 100);
    await api.cancelThumbnail(-1);
    await api.thumbnail(-1, path, 100);
    final running = [
      api.thumbnail(-2, path, 100),
      api.thumbnail(-3, path, 100),
    ];
    final waiting = expectLater(api.thumbnail(-4, path, 100), cancelled);
    await api.cancelThumbnail(-4);
    await waiting;
    await Future.wait(running);

    expect((await look(await ok(path))).$1, 'RGBW');
  }, timeout: timeout);
}
