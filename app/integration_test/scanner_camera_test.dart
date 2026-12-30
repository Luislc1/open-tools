// O que a ponte da câmera de documentos aceita e recusa. O simulador não tem
// essa câmera: aqui, um pedido aceito responde que ela não está disponível, e o
// gravador de página é conferido com uma imagem fictícia.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/core/result.dart';
import 'package:app/features/doc_scanner/data/camera/apple_document_camera.dart';
import 'package:app/features/doc_scanner/data/scanner.g.dart';
import 'package:app/features/doc_scanner/domain/document_camera.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'pdf_image_fixtures.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Matcher answers(String code) => throwsA(
    isA<PlatformException>()
        .having((e) => e.code, 'code', code)
        .having((e) => e.message, 'message', isNull)
        .having((e) => e.details, 'details', isNull),
  );

  Future<String> scanFolder() async =>
      File(await scanTemporaryFiles().newFilePath('')).parent.path;

  testWidgets('sem a câmera, falha tipada e nenhum arquivo', (tester) async {
    final files = scanTemporaryFiles();
    await files.deleteAll();
    final camera = AppleDocumentCamera(files: files);

    final result = await camera.scan();

    expect((result as Err).failure, isA<ScanCameraUnavailable>());
    expect(Directory(await scanFolder()).listSync(), isEmpty);
  });

  testWidgets('recusa pasta fora da temporária e prefixo fora da regra', (
    tester,
  ) async {
    final temporary = Directory.systemTemp;
    final api = DocumentCameraApi();
    final folder = await scanFolder();
    // Um atalho dentro da temporária que aponta para fora dela.
    final link = await Link('${temporary.path}/atalho_scanner_ficticio')
        .create(temporary.parent.path);
    addTearDown(link.delete);

    for (final outside in [
      temporary.path,
      temporary.parent.path,
      '$folder/../..',
      link.path,
      '${temporary.path}/nao_existe',
      'relativa',
    ]) {
      await expectLater(api.scan(outside, 'scan_'), answers('failed'));
    }
    for (final prefix in ['', '../', 'a/b_', 'semfim']) {
      await expectLater(api.scan(folder, prefix), answers('failed'));
    }
  });

  testWidgets('aceita a pasta do módulo, com e sem atalhos', (tester) async {
    final api = DocumentCameraApi();
    final folder = await scanFolder();
    final link = await Link(
      '${Directory.systemTemp.path}/atalho_scanner_interno',
    ).create(folder);
    addTearDown(link.delete);
    final resolved = Directory(folder).resolveSymbolicLinksSync();

    for (final accepted in {folder, resolved, link.path}) {
      await expectLater(api.scan(accepted, 'scan_'), answers('unavailable'));
    }
  });

  testWidgets('a página sai em pé e sem os dados da foto', (tester) async {
    final folder = await scanFolder();
    // Deitada, 64 por 32, marcada para girar 90 graus, com EXIF e GPS.
    final source = File('$folder/scan_ficticio_origem.jpg')
      ..writeAsBytesSync(jpegPhoto(orientation: 6).dirty);
    addTearDown(() => scanTemporaryFiles().deleteAll());

    final path = await ScannerPageTestApi().writePage(
      source.path,
      folder,
      'scan_',
    );
    final bytes = File(path).readAsBytesSync();

    final text = latin1.decode(bytes);
    for (final data in personalData) {
      expect(text, isNot(contains(data)));
    }
    expect(text, isNot(contains(latin1.decode(gpsBytes))));

    final codec = await ui.instantiateImageCodec(bytes);
    final image = (await codec.getNextFrame()).image;
    addTearDown(image.dispose);
    addTearDown(codec.dispose);
    expect((image.width, image.height), (32, 64));
    final pixels = (await image.toByteData())!;
    // O centro de cada quadrante, depois de girar.
    for (final (x, y, red, green, blue) in [
      (8, 16, 0, 0, 255),
      (24, 16, 255, 0, 0),
      (8, 48, 255, 255, 255),
      (24, 48, 0, 255, 0),
    ]) {
      final at = (y * image.width + x) * 4;
      expect(pixels.getUint8(at), closeTo(red, 40), reason: '$x,$y');
      expect(pixels.getUint8(at + 1), closeTo(green, 40), reason: '$x,$y');
      expect(pixels.getUint8(at + 2), closeTo(blue, 40), reason: '$x,$y');
    }
  });
}
