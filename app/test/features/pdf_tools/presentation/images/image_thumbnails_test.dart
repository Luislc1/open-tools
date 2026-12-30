import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/features/pdf_tools/domain/image_pdf_builder.dart';
import 'package:app/features/pdf_tools/presentation/images/image_files.dart';
import 'package:app/features/pdf_tools/presentation/images/image_thumbnails.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import 'images_support.dart';

PdfImage image(String name, {int orientation = 1}) => PdfImage(
  file: fakeFile(name),
  pixelWidth: 400,
  pixelHeight: 300,
  exifOrientation: orientation,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<void> pump() => Future<void>.delayed(Duration.zero);

  test('decodifica uma por vez, da última à vista para trás', () async {
    final fake = FakeThumbnails()..gate = Completer<void>();
    final thumbnails = ImageThumbnails(fake.load);
    for (var id = 0; id < 3; id++) {
      thumbnails.show(id, image('$id.jpg'));
    }
    await pump();
    expect(fake.asked, ['2.jpg']);
    thumbnails.hide(1);
    fake.gate!.complete();
    await pump();

    expect(fake.asked, ['2.jpg', '0.jpg']);
    thumbnails.dispose();
  });

  test('passa do limite, solta as fora da vista', () async {
    final fake = FakeThumbnails();
    final thumbnails = ImageThumbnails(fake.load, capacity: 2);
    for (var id = 0; id < 4; id++) {
      thumbnails.show(id, image('$id.jpg'));
      await pump();
      thumbnails.hide(id);
    }

    expect(thumbnails.cached, 2);
    expect(
      [for (final made in fake.made) made.debugDisposed],
      [true, true, false, false],
    );
    thumbnails.dispose();
    expect(fake.made.every((made) => made.debugDisposed), isTrue);
  });

  test('a que sai da lista é solta, mesmo chegando atrasada', () async {
    final fake = FakeThumbnails();
    final thumbnails = ImageThumbnails(fake.load);
    final shown = thumbnails.show(1, image('a.jpg'));
    await pump();
    thumbnails.forget(1);
    expect(shown.value, isNull);
    expect(fake.made.single.debugDisposed, isTrue);

    fake.gate = Completer<void>();
    thumbnails.show(2, image('b.jpg'));
    await pump();
    thumbnails.forget(2);
    fake.gate!.complete();
    await pump();
    expect(fake.made.last.debugDisposed, isTrue);
    expect(thumbnails.cached, 0);
    thumbnails.dispose();
  });

  test('a que chega depois de sair da tela inteira é solta', () async {
    final fake = FakeThumbnails()..gate = Completer<void>();
    final thumbnails = ImageThumbnails(fake.load);
    thumbnails.show(1, image('a.jpg'));
    await pump();
    thumbnails.dispose();
    fake.gate!.complete();
    await pump();

    expect(fake.made.single.debugDisposed, isTrue);
  });

  test('decodifica o arquivo reduzido; o que não abre fica sem', () async {
    final folder = await Directory.systemTemp.createTemp('miniaturas');
    addTearDown(() => folder.delete(recursive: true));
    final original = testImage(800, 400);
    final png = await original.toByteData(format: ui.ImageByteFormat.png);
    original.dispose();
    final good = File('${folder.path}/a.png')
      ..writeAsBytesSync(png!.buffer.asUint8List());
    final bad = File('${folder.path}/b.png')..writeAsBytesSync([1, 2, 3]);
    PdfImage at(File file) => PdfImage(
      file: PickedFile(path: file.path, name: 'x.png'),
      pixelWidth: 800,
      pixelHeight: 400,
    );

    final thumbnail = await loadImageThumbnail(at(good), 100);
    expect((thumbnail!.width, thumbnail.height), (100, 50));
    thumbnail.dispose();
    expect(await loadImageThumbnail(at(bad), 100), isNull);
    expect(await loadImageThumbnail(at(File('${folder.path}/c')), 100), isNull);
    expect(await readFileSize(bad.path), 3);
    expect(await readFileSize('${folder.path}/c'), isNull);
  });

  test('não abre o que é grande demais para decodificar', () async {
    final folder = await Directory.systemTemp.createTemp('miniaturas');
    addTearDown(() => folder.delete(recursive: true));
    final original = testImage(8, 8);
    final png = await original.toByteData(format: ui.ImageByteFormat.png);
    original.dispose();
    File write(String name, List<int> bytes) =>
        File('${folder.path}/$name')..writeAsBytesSync(bytes);
    Future<bool> loads(File file, int width, int height) async {
      final thumbnail = await loadImageThumbnail(
        PdfImage(
          file: PickedFile(path: file.path, name: 'foto.jpg'),
          pixelWidth: width,
          pixelHeight: height,
        ),
        100,
      );
      thumbnail?.dispose();
      return thumbnail != null;
    }

    final small = write('a', png!.buffer.asUint8List());
    expect(await loads(small, 4000, 4000), isTrue);
    expect(await loads(small, 4000, 4001), isFalse);
    // O JPEG é decodificado já reduzido, e o nome não conta.
    final jpeg = write('b', base64Decode(_jpeg));
    expect(await loads(jpeg, 8000, 6000), isTrue);

    final heavy = write('c', png.buffer.asUint8List());
    heavy.openSync(mode: FileMode.append)
      ..setPositionSync(maxThumbnailBytes)
      ..writeByteSync(0)
      ..closeSync();
    expect(await loads(heavy, 8, 8), isFalse);
  });

  test('gira só o que o decodificador não girou', () {
    final raw = testImage(4, 3);
    final turned = testImage(3, 4);
    expect(thumbnailQuarterTurns(image('a', orientation: 6), raw), 1);
    expect(thumbnailQuarterTurns(image('a', orientation: 8), raw), 3);
    expect(thumbnailQuarterTurns(image('a', orientation: 6), turned), 0);
    expect(thumbnailQuarterTurns(image('a', orientation: 3), turned), 0);
  });
}

/// Um JPEG verde de 8 por 8.
const _jpeg =
    '/9j/4AAQSkZJRgABAQAASABIAAD/4QBMRXhpZgAATU0AKgAAAAgAAYdpAAQAAAABAAAAGgAAAAAAA6ABAAMAAAABAAEAAKACAAQAAAABAAAACKADAAQAAAABAAAACAAAAAD/7QA4UGhvdG9zaG9wIDMuMAA4QklNBAQAAAAAAAA4QklNBCUAAAAAABDUHYzZjwCyBOmACZjs+EJ+/8AAEQgACAAIAwEiAAIRAQMRAf/EAB8AAAEFAQEBAQEBAAAAAAAAAAABAgMEBQYHCAkKC//EALUQAAIBAwMCBAMFBQQEAAABfQECAwAEEQUSITFBBhNRYQcicRQygZGhCCNCscEVUtHwJDNicoIJChYXGBkaJSYnKCkqNDU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6g4SFhoeIiYqSk5SVlpeYmZqio6Slpqeoqaqys7S1tre4ubrCw8TFxsfIycrS09TV1tfY2drh4uPk5ebn6Onq8fLz9PX29/j5+v/EAB8BAAMBAQEBAQEBAQEAAAAAAAABAgMEBQYHCAkKC//EALURAAIBAgQEAwQHBQQEAAECdwABAgMRBAUhMQYSQVEHYXETIjKBCBRCkaGxwQkjM1LwFWJy0QoWJDThJfEXGBkaJicoKSo1Njc4OTpDREVGR0hJSlNUVVZXWFlaY2RlZmdoaWpzdHV2d3h5eoKDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXGx8jJytLT1NXW19jZ2uLj5OXm5+jp6vLz9PX29/j5+v/bAEMAAgICAgICAwICAwUDAwMFBgUFBQUGCAYGBgYGCAoICAgICAgKCgoKCgoKCgwMDAwMDA4ODg4ODw8PDw8PDw8PD//bAEMBAgICBAQEBwQEBxALCQsQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEP/dAAQAAf/aAAwDAQACEQMRAD8Aw6KKK/Jz8vP/2Q==';
