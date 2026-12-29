import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app/core/result.dart';
import 'package:app/features/qr_generator/data/export/logo_decoder.dart';
import 'package:app/features/qr_generator/data/logo/gallery_logo_picker.dart';
import 'package:app/features/qr_generator/domain/logo_picker.dart';
import 'package:app/features/qr_generator/domain/qr_style.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/results.dart';
import '../export/support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory directory;
  setUp(() => directory = Directory.systemTemp.createTempSync('logo-'));
  tearDown(() => directory.deleteSync(recursive: true));

  /// A cópia temporária que o seletor criaria.
  File copy(List<int> bytes) =>
      File('${directory.path}/image_picker_ficticio.jpg')
        ..writeAsBytesSync(bytes);

  Future<Result<LogoPick>> pick(File file) =>
      GalleryLogoPicker(pickPath: () async => file.path).pick();

  Future<LogoImage> picked(List<int> bytes) async {
    final file = copy(bytes);
    final image = (ok(await pick(file)) as LogoPicked).image;
    expect(file.existsSync(), isFalse, reason: 'cópia temporária apagada');
    return image;
  }

  Future<void> expectRejected(List<int> bytes) async {
    final file = copy(bytes);
    final result = await pick(file);
    expect(result, isA<Err<LogoPick>>());
    expect((result as Err<LogoPick>).failure, isA<LogoUnsupportedImage>());
    expect(file.existsSync(), isFalse, reason: 'cópia temporária apagada');
  }

  test('a imagem grande é reduzida para 1024 na proporção', () async {
    final source = pngLogo(1500, 1000, (_, _) => 0x2040C0FF);

    final image = await picked(source.bytes);
    final pixels = await Pixels.decode(image.bytes);

    expect(image.format, LogoFormat.png);
    expect((pixels.width, pixels.height), (1024, 683));
    expect(pixels.rgb(500, 300), 0x2040C0);
    // Opaca, vai em RGB.
    expect(image.bytes[25], 2);
  });

  test('a imagem pequena não é ampliada e a transparência fica', () async {
    final source = pngLogo(40, 20, (x, _) => x < 20 ? 0x00000000 : 0xFF0000FF);

    final image = await picked(source.bytes);
    final pixels = await Pixels.decode(image.bytes);

    expect((pixels.width, pixels.height), (40, 20));
    expect(image.bytes[25], 6, reason: 'RGBA');
    expect(pixels.rgb(30, 10), 0xFF0000);
  });

  test('a orientação é aplicada e o EXIF fica para trás', () async {
    const marker = 'LOCAL-FICTICIO-DA-FOTO';

    final image = await picked(jpegWithExif(marker));
    final pixels = await Pixels.decode(image.bytes);

    // 16 x 8 com vermelho à esquerda, girada 90 graus: vermelho em cima.
    expect((pixels.width, pixels.height), (8, 16));
    expect(pixels.rgb(4, 1) >> 16, greaterThan(200));
    expect(pixels.rgb(4, 14) & 0xFF, greaterThan(200));
    expect(pngChunks(image.bytes), ['IHDR', 'IDAT', 'IEND']);
    expect(latin1.decode(image.bytes), isNot(contains(marker)));
    expect(latin1.decode(image.bytes), isNot(contains('Exif')));
  });

  test('arquivo acima de 20 MB é recusado e apagado', () async {
    final file = copy(pngLogo(2, 2, (_, _) => 0xFF).bytes);
    file.openSync(mode: FileMode.append)
      ..truncateSync(maxLogoBytes + 1)
      ..closeSync();

    final result = await pick(file);

    expect((result as Err<LogoPick>).failure, isA<LogoUnsupportedImage>());
    expect(file.existsSync(), isFalse);
  });

  test('lado acima do limite é recusado', () async {
    await expectRejected(pngLogo(maxLogoSide + 1, 1, (_, _) => 0xFF).bytes);
  });

  test('PNG animado é recusado', () async {
    final still = pngLogo(4, 4, (_, _) => 0xFF).bytes;
    // Bloco acTL logo depois do IHDR, que ocupa 33 bytes.
    final animated = [
      ...still.take(33),
      0,
      0,
      0,
      8,
      ...ascii.encode('acTL'),
      ...List.filled(12, 0),
      ...still.skip(33),
    ];

    await expectRejected(animated);
  });

  test('o que não é PNG nem JPEG, ou não abre, é recusado', () async {
    await expectRejected(const []);
    await expectRejected(ascii.encode('GIF89a arquivo de teste'));
    // Começo de um HEIC: o seletor do iOS o converte antes de chegar aqui.
    await expectRejected([0, 0, 0, 24, ...ascii.encode('ftypheic0000')]);
    await expectRejected(pngLogo(40, 40, (_, _) => 0xFF).bytes.sublist(0, 30));
    await expectRejected([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3]);
  });

  test('arquivo que sumiu vira imagem recusada', () async {
    final result = await pick(File('${directory.path}/nada.png'));

    expect((result as Err<LogoPick>).failure, isA<LogoUnsupportedImage>());
  });

  test('só abre o seletor de novo quando o pedido anterior termina', () async {
    final answers = [Completer<String?>(), Completer<String?>()];
    var opened = 0;
    final picker = GalleryLogoPicker(pickPath: () => answers[opened++].future);
    final first = copy(pngLogo(8, 8, (_, _) => 0x202020FF).bytes);

    final one = picker.pick();
    final two = picker.pick();
    await pumpEventQueue();
    expect(opened, 1);

    answers[0].complete(first.path);
    expect(ok(await one), isA<LogoPicked>());
    await pumpEventQueue();
    expect(opened, 2);
    expect(first.existsSync(), isFalse);

    answers[1].complete(null);
    expect(ok(await two), isA<LogoPickCancelled>());
  });

  test('um pedido que falha não trava o seguinte', () async {
    var calls = 0;
    final picker = GalleryLogoPicker(
      pickPath: () async => calls++ == 0 ? throw StateError('falhou') : null,
    );

    await expectLater(picker.pick(), throwsStateError);
    expect(ok(await picker.pick()), isA<LogoPickCancelled>());
  });

  test('apaga só as cópias do seletor que sobraram', () async {
    File create(String name) =>
        File('${directory.path}/$name')..writeAsBytesSync([1]);
    final copies = [
      create('image_picker_ficticio-1.jpg'),
      create('image_picker_ficticio-2.png'),
    ];
    final others = [create('foto.jpg'), create('meu_image_picker_.jpg')];
    final folder = Directory('${directory.path}/image_picker_pasta')
      ..createSync();
    final inside = create('image_picker_pasta/foto.jpg');

    await GalleryLogoPicker(temporary: directory).deleteLeftoverCopies();

    expect(copies.where((f) => f.existsSync()), isEmpty);
    expect(others.where((f) => !f.existsSync()), isEmpty);
    expect(folder.existsSync(), isTrue);
    expect(inside.existsSync(), isTrue);
  });

  test('sem a pasta temporária, a limpeza não falha', () async {
    final picker = GalleryLogoPicker(
      temporary: Directory('${directory.path}/nao-existe'),
    );

    await expectLater(picker.deleteLeftoverCopies(), completes);
  });

  test('desistir não é falha', () async {
    final picker = GalleryLogoPicker(pickPath: () async => null);

    expect(ok(await picker.pick()), isA<LogoPickCancelled>());
  });

  Future<Result<LogoPick>> pickThrowing(Object error) =>
      GalleryLogoPicker(pickPath: () async => throw error).pick();

  test('acesso negado ou restrito vira permissão negada', () async {
    for (final code in ['photo_access_denied', 'photo_access_restricted']) {
      final result = await pickThrowing(PlatformException(code: code));

      expect((result as Err<LogoPick>).failure, isA<LogoPermissionDenied>());
    }
  });

  test('as demais falhas do seletor', () async {
    expect(
      ok(await pickThrowing(PlatformException(code: 'multiple_request'))),
      isA<LogoPickCancelled>(),
    );
    for (final error in <Object>[
      PlatformException(code: 'invalid_image'),
      MissingPluginException(),
    ]) {
      final result = await pickThrowing(error);

      expect((result as Err<LogoPick>).failure, isA<LogoUnsupportedImage>());
    }
  });
}
