import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app/features/pdf_tools/domain/image_pdf_builder.dart';
import 'package:app/features/pdf_tools/presentation/images/image_files.dart';
import 'package:app/features/pdf_tools/presentation/images/image_thumbnails.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import 'images_support.dart';

PdfImage image(String name) =>
    PdfImage(file: fakeFile(name), pixelWidth: 400, pixelHeight: 300);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<void> pump() => Future<void>.delayed(Duration.zero);

  ImageThumbnails thumbnailsOf(FakeThumbnails fake, {int capacity = 60}) =>
      ImageThumbnails(fake, decode: fake.decode, capacity: capacity);

  test('pede duas por vez, da última à vista para trás', () async {
    final fake = FakeThumbnails()..gate = Completer<void>();
    final thumbnails = thumbnailsOf(fake);
    for (var id = 0; id < 4; id++) {
      thumbnails.show(id, image('$id.jpg'));
    }
    await pump();
    expect(fake.asked, ['3.jpg', '2.jpg']);
    thumbnails.hide(1);
    fake.gate!.complete();
    await pump();

    expect(fake.asked, ['3.jpg', '2.jpg', '0.jpg']);
    expect(fake.sides, everyElement(176));
    thumbnails.dispose();
  });

  test('a linha que sai é cancelada, mas a vaga só abre na resposta', () async {
    final fake = FakeThumbnails()..gate = Completer<void>();
    final thumbnails = thumbnailsOf(fake);
    thumbnails.show(1, image('a.jpg'));
    thumbnails.show(2, image('b.jpg'));
    await pump();
    thumbnails.hide(1);
    expect(
      [for (final token in fake.cancellations) token.isCancelled],
      [false, true],
    );
    final again = thumbnails.show(1, image('a.jpg'));
    await pump();
    expect(fake.asked, ['b.jpg', 'a.jpg']);

    fake.gate!.complete();
    await pump();

    expect(fake.asked, ['b.jpg', 'a.jpg', 'a.jpg']);
    expect(again.value, isNotNull);
    expect(fake.made, hasLength(2));
    thumbnails.dispose();
  });

  test('a mesma linha duas vezes só cancela quando as duas saem', () async {
    final fake = FakeThumbnails()..gate = Completer<void>();
    final thumbnails = thumbnailsOf(fake);
    thumbnails.show(1, image('a.jpg'));
    thumbnails.show(1, image('a.jpg'));
    await pump();
    thumbnails.hide(1);
    expect(fake.cancellations.single.isCancelled, isFalse);
    thumbnails.hide(1);
    expect(fake.cancellations.single.isCancelled, isTrue);
    fake.gate!.complete();
    await pump();
    expect(thumbnails.cached, 0);
    thumbnails.dispose();
  });

  test('a que falha fica sem e é pedida de novo ao voltar', () async {
    final fake = FakeThumbnails()..failure = const PdfOperationFailed();
    final thumbnails = thumbnailsOf(fake);
    final shown = thumbnails.show(1, image('a.jpg'));
    await pump();
    expect(shown.value, isNull);
    expect(fake.made, isEmpty);

    thumbnails.hide(1);
    fake.failure = null;
    final again = thumbnails.show(1, image('a.jpg'));
    await pump();
    expect(again.value, isNotNull);
    thumbnails.dispose();
  });

  test('passa do limite, solta as fora da vista', () async {
    final fake = FakeThumbnails();
    final thumbnails = thumbnailsOf(fake, capacity: 2);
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

  test('a guardada volta sem novo pedido e passa a ser a mais usada', () async {
    final fake = FakeThumbnails();
    final thumbnails = thumbnailsOf(fake, capacity: 2);
    Future<void> visit(int id) async {
      thumbnails.show(id, image('$id.jpg'));
      await pump();
      thumbnails.hide(id);
    }

    await visit(1);
    await visit(2);
    final back = thumbnails.show(1, image('1.jpg'));
    expect(back.value, same(fake.made.first));
    thumbnails.hide(1);
    await visit(3);
    expect(fake.asked, ['1.jpg', '2.jpg', '3.jpg']);
    expect(
      [for (final made in fake.made) made.debugDisposed],
      [false, true, false],
    );
    thumbnails.dispose();
  });

  test('as à vista não são soltas, mesmo acima do limite', () async {
    final fake = FakeThumbnails();
    final thumbnails = thumbnailsOf(fake, capacity: 1);
    thumbnails.show(1, image('1.jpg'));
    thumbnails.show(2, image('2.jpg'));
    await pump();
    expect(fake.made.where((made) => made.debugDisposed), isEmpty);
    thumbnails.dispose();
  });

  test('a que sai da lista é solta ou cancelada', () async {
    final fake = FakeThumbnails();
    final thumbnails = thumbnailsOf(fake);
    final shown = thumbnails.show(1, image('a.jpg'));
    await pump();
    thumbnails.forget(1);
    expect(shown.value, isNull);
    expect(fake.made.single.debugDisposed, isTrue);

    fake.gate = Completer<void>();
    thumbnails.show(2, image('b.jpg'));
    await pump();
    thumbnails.forget(2);
    expect(fake.cancellations.last.isCancelled, isTrue);
    fake.gate!.complete();
    await pump();
    expect(fake.made, hasLength(1));
    expect(thumbnails.cached, 0);
    thumbnails.dispose();
  });

  test('sair cancela o que está em andamento', () async {
    final fake = FakeThumbnails()..gate = Completer<void>();
    final thumbnails = thumbnailsOf(fake);
    for (var id = 0; id < 3; id++) {
      thumbnails.show(id, image('$id.jpg'));
    }
    await pump();
    thumbnails.dispose();
    fake.gate!.complete();
    await pump();

    expect(fake.cancellations.every((token) => token.isCancelled), isTrue);
    expect(fake.asked, hasLength(2));
    expect(fake.made, isEmpty);
  });

  test('a que fica pronta depois de cancelada é solta', () async {
    final decoding = Completer<ui.Image?>();
    final thumbnails = ImageThumbnails(
      FakeThumbnails(),
      decode: (_) => decoding.future,
    );
    final shown = thumbnails.show(1, image('a.jpg'));
    await pump();
    thumbnails.hide(1);
    final late = testImage();
    decoding.complete(late);
    await pump();

    expect(late.debugDisposed, isTrue);
    expect(shown.value, isNull);
  });

  test('decodifica os bytes, e o que não abre fica sem', () async {
    final original = testImage(8, 4);
    final png = await original.toByteData(format: ui.ImageByteFormat.png);
    original.dispose();

    final thumbnail = await decodeThumbnail(png!.buffer.asUint8List());
    expect((thumbnail!.width, thumbnail.height), (8, 4));
    thumbnail.dispose();
    expect(await decodeThumbnail(Uint8List.fromList([1, 2, 3])), isNull);
  });

  test('o tamanho do que não existe fica sem', () async {
    final folder = await Directory.systemTemp.createTemp('miniaturas');
    addTearDown(() => folder.delete(recursive: true));
    final file = File('${folder.path}/a')..writeAsBytesSync([1, 2, 3]);

    expect(await readFileSize(file.path), 3);
    expect(await readFileSize('${folder.path}/c'), isNull);
  });
}
