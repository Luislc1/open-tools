import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/core/result.dart';
import 'package:app/features/pdf_tools/data/files/pdf_temporary_files.dart';
import 'package:app/features/pdf_tools/data/images/apple_image_pdf_builder.dart';
import 'package:app/features/pdf_tools/data/reader/apple_pdf_reader.dart';
import 'package:app/features/pdf_tools/data/reader/pdf.g.dart';
import 'package:app/features/pdf_tools/domain/image_pdf_builder.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'pdf_image_fixtures.dart';

/// Precisa do simulador ou de um aparelho iOS. As imagens são geradas aqui, com
/// dados fictícios, numa pasta temporária apagada no fim.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const timeout = Timeout(Duration(minutes: 3));
  final reader = ApplePdfReader();
  late Directory temporary;
  late AppleImagePdfBuilder builder;
  var count = 0;

  setUpAll(() async {
    temporary = await Directory.systemTemp.createTemp('pdf_image_');
    builder = AppleImagePdfBuilder(
      files: PdfTemporaryFiles(temporary: temporary),
    );
  });

  tearDownAll(() => temporary.delete(recursive: true));

  T ok<T>(Result<T> result) {
    if (result case Err(:final failure)) fail('falhou: $failure');
    return (result as Ok<T>).value;
  }

  /// Sem extensão que ajude: o formato vem dos bytes.
  Future<PickedFile> picked(List<int> bytes) async {
    final file = File('${temporary.path}/escolhida ${count++} ção.jpg');
    await file.writeAsBytes(bytes);
    return PickedFile(path: file.path, name: 'exemplo.jpg');
  }

  List<String> generated() {
    final folder = Directory(
      '${temporary.path}/${PdfTemporaryFiles.folderName}',
    );
    if (!folder.existsSync()) return const [];
    return [for (final entry in folder.listSync()) entry.path];
  }

  Future<PdfOutput> build(
    List<PickedFile> files,
    ImagePageSize size, {
    PdfProgressListener? onProgress,
  }) async => ok(
    await builder.build(
      [
        for (final file in files)
          ImagePageLayout.of(ok(await builder.inspect(file)), size),
      ],
      name: 'fotos',
      onProgress: onProgress,
    ),
  );

  /// O arquivo como texto, seguido do conteúdo dos fluxos comprimidos.
  Future<String> contents(PdfOutput output) async {
    final raw = latin1.decode(await File(output.path).readAsBytes());
    final all = StringBuffer(raw);
    for (final match in RegExp(
      r'stream\r?\n(.*?)\r?\nendstream',
      dotAll: true,
    ).allMatches(raw)) {
      try {
        all.write(latin1.decode(zlib.decode(latin1.encode(match[1]!))));
      } on FormatException {
        // Não é Flate, como o JPEG.
      }
    }
    return all.toString();
  }

  List<(double, double)> pageSizes(String pdf) => [
    for (final match in RegExp(
      r'/MediaBox\s*\[\s*0 0 ([\d.]+) ([\d.]+)\s*\]',
    ).allMatches(pdf))
      (double.parse(match[1]!), double.parse(match[2]!)),
  ];

  void expectNoPersonalData(String pdf) {
    for (final text in personalData) {
      expect(pdf.contains(text), isFalse, reason: text);
    }
    expect(pdf.contains(latin1.decode(gpsBytes)), isFalse, reason: 'GPS');
  }

  /// As cores dos quadrantes da página, na leitura: cima à esquerda e à direita,
  /// baixo à esquerda e à direita. Também devolve a proporção da miniatura.
  Future<(String, double)> look(
    PdfOutput output,
    int pageNumber, {
    double inset = 0.25,
  }) async {
    final pdf = ok(
      await reader.read(PickedFile(path: output.path, name: output.name)),
    );
    final png = ok(
      await reader.thumbnail(pdf, pageNumber: pageNumber, maxSide: 200),
    );
    final codec = await ui.instantiateImageCodec(png);
    final image = (await codec.getNextFrame()).image;
    final pixels = (await image.toByteData())!;
    final (width, height) = (image.width, image.height);
    image.dispose();
    codec.dispose();
    String color(double x, double y) {
      final at =
          ((y * (height - 1)).round() * width + (x * (width - 1)).round()) * 4;
      // Com folga para o perfil de cor e a compressão.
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

    final far = 1 - inset;
    return (
      color(inset, inset) +
          color(far, inset) +
          color(inset, far) +
          color(far, far),
      width / height,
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

  testWidgets('JPEG entra byte a byte, sem nenhum dado da foto', (_) async {
    for (final progressive in [false, true]) {
      final photo = jpegPhoto(progressive: progressive);
      final file = await picked(photo.dirty);
      final progress = <PdfProgress>[];

      final output = await build(
        [file],
        ImagePageSize.image,
        onProgress: progress.add,
      );
      final pdf = await contents(output);

      expect(pdf, contains(latin1.decode(photo.clean)));
      expect(pdf, contains('DCTDecode'));
      expectNoPersonalData(pdf);
      expect(pageSizes(pdf), contains((64.0, 32.0)));
      expect((await look(output, 1)).$1, 'RGBW');
      expect(progress.last, isA<PdfSaving>());
      expect(await File(file.path).readAsBytes(), photo.dirty);
    }
  }, timeout: timeout);

  testWidgets('JPEG de 12 bits é redesenhado, sem levar o arquivo', (_) async {
    final photo = jpegPhoto(deep: true);

    final output = await build([
      await picked(photo.dirty),
    ], ImagePageSize.image);
    final pdf = await contents(output);

    expectNoPersonalData(pdf);
    expect(pdf, isNot(contains('DCTDecode')));
    expect((await look(output, 1)).$1, 'RGBW');
  }, timeout: timeout);

  testWidgets('JPEG sem perdas é recusado, sem levar o arquivo', (_) async {
    final lossless = losslessJpeg();
    for (final text in ['CameraFicticia', 'COMENTARIO-FICTICIO', 'Exif']) {
      expect(latin1.decode(lossless), contains(text));
    }
    final file = await picked(lossless);

    final inspected = await builder.inspect(file);

    expect(
      (inspected as Err<PdfImage>).failure,
      isA<PdfUnsupportedImage>().having(
        (f) => f.reason,
        'reason',
        UnsupportedImageReason.unsupportedFormat,
      ),
    );

    // Como se o arquivo tivesse mudado depois da inspeção: nem a ponte o
    // desenha, e a página seguinte sai limpa.
    final api = PdfImageApi();
    final path = await PdfTemporaryFiles(temporary: temporary)
        .newFilePath('pdf');
    final placement = PdfImagePlacement(
      pageWidth: 64,
      pageHeight: 32,
      left: 0,
      top: 0,
      width: 64,
      height: 32,
      exifOrientation: 1,
    );
    await api.begin(-3, path);
    await expectLater(
      api.addImage(-3, file.path, placement, 0),
      throwsA(
        isA<PlatformException>().having(
          (e) => e.code,
          'code',
          'unsupported-format',
        ),
      ),
    );
    await api.addImage(
      -3,
      (await picked(jpegPhoto().dirty)).path,
      placement,
      0,
    );
    await api.finish(-3);

    expectNoPersonalData(await contents(PdfOutput(path: path, name: 'x.pdf')));
  }, timeout: timeout);

  testWidgets('a orientação é aplicada no desenho, sem corte', (_) async {
    for (final MapEntry(key: orientation, value: quadrants) in seen.entries) {
      for (final bytes in [
        jpegPhoto(orientation: orientation).dirty,
        pngPhoto(orientation: orientation),
      ]) {
        final file = await picked(bytes);
        final image = ok(await builder.inspect(file));
        expect(image.exifOrientation, orientation);
        expect((image.pixelWidth, image.pixelHeight), (64, 32));

        final output = await build([file], ImagePageSize.image);
        final (colors, ratio) = await look(output, 1, inset: 0.05);

        expect(colors, quadrants, reason: 'orientação $orientation');
        expect(ratio, closeTo(orientation >= 5 ? 0.5 : 2, 0.02));
      }
    }
  }, timeout: timeout);

  testWidgets('em A4, cada imagem encaixa e fica no centro', (_) async {
    final output = await build([
      await picked(jpegPhoto().dirty),
      await picked(pngPhoto(orientation: 6)),
    ], ImagePageSize.a4);
    final sizes = pageSizes(await contents(output));

    const short = ImagePageLayout.a4ShortSide;
    const long = ImagePageLayout.a4LongSide;
    for (final (width, height) in [(long, short), (short, long)]) {
      expect(
        sizes.any(
          (s) => (s.$1 - width).abs() < 0.01 && (s.$2 - height).abs() < 0.01,
        ),
        isTrue,
      );
    }
    // Deitada: a imagem de 2 por 1 toca as laterais e sobra branco em cima e
    // embaixo. Em pé: a de 1 por 2 toca em cima e embaixo.
    final first = await look(output, 1, inset: 0.02);
    expect(first.$1, 'WWWW');
    expect((await look(output, 1, inset: 0.2)).$1, 'RGBW');
    expect(first.$2, closeTo(long / short, 0.02));
    expect((await look(output, 2)).$1, 'BRWG');
  }, timeout: timeout);

  testWidgets('HEIC vira JPEG, em pé e sem os dados da origem', (_) async {
    final original = heicPhoto();
    for (final text in ['CameraFicticia', '2001:02:03', 'Exif']) {
      expect(latin1.decode(original), contains(text));
    }
    final file = await picked(original);
    expect(ok(await builder.inspect(file)).exifOrientation, 6);

    final output = await build([file], ImagePageSize.image);
    final pdf = await contents(output);

    expect(pdf, contains('DCTDecode'));
    expect(pdf, contains('ICCBased'));
    expectNoPersonalData(pdf);
    final (colors, ratio) = await look(output, 1);
    expect(colors, 'BRWG');
    expect(ratio, closeTo(0.5, 0.02));
  }, timeout: timeout);

  testWidgets('junta vários formatos sem os dados de nenhum', (_) async {
    final output = await build([
      await picked(jpegPhoto().dirty),
      await picked(pngPhoto()),
      await picked(heicPhoto()),
    ], ImagePageSize.a4);
    final pdf = await contents(output);

    expectNoPersonalData(pdf);
    final source = ok(
      await reader.read(PickedFile(path: output.path, name: output.name)),
    );
    expect(source.pageCount, 3);
  }, timeout: timeout);

  testWidgets('recusa o que não usa, pelo conteúdo', (_) async {
    Future<UnsupportedImageReason> reason(List<int> bytes) async {
      final result = await builder.inspect(await picked(bytes));
      final failure = (result as Err<PdfImage>).failure;
      return (failure as PdfUnsupportedImage).reason;
    }

    List<int> boxed(String brands) => [
      ...[0, 0, 0, 8 + brands.length],
      ...latin1.encode('ftyp$brands'),
      ...List.filled(32, 0),
    ];

    for (final bytes in [
      latin1.encode('GIF89a\x01\x00\x01\x00\x00\x00\x00;'),
      latin1.encode('RIFF\x1A\x00\x00\x00WEBPVP8 '),
      latin1.encode('II*\x00\x08\x00\x00\x00'),
      boxed('avif\x00\x00\x00\x00mif1'),
      boxed('mif1\x00\x00\x00\x00avif'),
      boxed('crx \x00\x00\x00\x01isom'),
      latin1.encode('%PDF-1.7\n'),
    ]) {
      expect(await reason(bytes), UnsupportedImageReason.unsupportedFormat);
    }

    final jpeg = jpegPhoto().clean;
    final png = pngPhoto();
    final heic = heicPhoto();
    for (final bytes in [
      <int>[],
      jpeg.sublist(0, jpeg.length - 8),
      png.sublist(0, png.length - 20),
      heic.sublist(0, heic.length ~/ 2),
    ]) {
      expect(await reason(bytes), UnsupportedImageReason.unreadable);
    }

    expect(await reason(hugePng()), UnsupportedImageReason.tooLarge);
  }, timeout: timeout);

  testWidgets('imagem que estragou depois da inspeção não deixa arquivo', (
    _,
  ) async {
    final good = await picked(jpegPhoto().dirty);
    final bad = await picked(pngPhoto());
    final pages = [
      for (final file in [good, bad])
        ImagePageLayout.of(ok(await builder.inspect(file)), ImagePageSize.a4),
    ];
    await File(bad.path).writeAsString('estragado');
    final before = generated().length;

    final result = await builder.build(pages, name: 'fotos');

    expect(
      (result as Err<PdfOutput>).failure,
      isA<PdfUnsupportedImage>().having(
        (f) => f.reason,
        'reason',
        UnsupportedImageReason.unreadable,
      ),
    );
    expect(generated(), hasLength(before));
  }, timeout: timeout);

  testWidgets('cancelar na gravação final não deixa arquivo', (_) async {
    final image = ok(await builder.inspect(await picked(jpegPhoto().dirty)));
    final cancellation = PdfCancellation();
    final before = generated().length;

    final result = await builder.build(
      [ImagePageLayout.of(image, ImagePageSize.a4)],
      name: 'fotos',
      cancellation: cancellation,
      onProgress: (progress) {
        if (progress is PdfSaving) cancellation.cancel();
      },
    );

    expect((result as Err<PdfOutput>).failure, isA<PdfCancelled>());
    expect(generated(), hasLength(before));
  }, timeout: timeout);

  testWidgets('a ponte confere o espaço e só grava na pasta do PDF', (_) async {
    final api = PdfImageApi();
    final photo = await picked(jpegPhoto().dirty);
    final files = PdfTemporaryFiles(temporary: temporary);
    final path = await files.newFilePath('pdf');
    final placement = PdfImagePlacement(
      pageWidth: 64,
      pageHeight: 32,
      left: 0,
      top: 0,
      width: 64,
      height: 32,
      exifOrientation: 1,
    );
    Matcher code(String value) =>
        throwsA(isA<PlatformException>().having((e) => e.code, 'code', value));

    await expectLater(
      api.begin(-1, '${temporary.path}/fora.pdf'),
      code('failed'),
    );
    await api.begin(-2, path);
    await expectLater(
      api.addImage(-2, photo.path, placement, 1 << 60),
      code('out-of-space'),
    );
    await api.discard(-2);

    expect(File(path).existsSync(), isFalse);
    expect(File('${temporary.path}/fora.pdf').existsSync(), isFalse);
  }, timeout: timeout);
}
