// As regras da escolha e da cópia são exercitadas pelo PDF, em
// system_pdf_file_picker_test.dart. Aqui fica o que outro módulo usa: a própria
// pasta, a galeria, os Arquivos e o descarte.
import 'dart:io';

import 'package:app/core/files/temporary_files.dart';
import 'package:app/core/photos/photos.g.dart';
import 'package:app/core/photos/system_photo_picker.dart';
import 'package:app/core/result.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory temporary;
  late Directory elsewhere;
  late _FakeGallery gallery;
  late List<XFile> documents;
  late List<String> askedTypes;
  late SystemPhotoPicker picker;

  setUp(() async {
    temporary = await Directory.systemTemp.createTemp('photo_picker_tmp');
    elsewhere = await Directory.systemTemp.createTemp('photo_picker_originais');
    gallery = _FakeGallery();
    documents = [];
    askedTypes = [];
    picker = SystemPhotoPicker(
      files: TemporaryFiles(
        'doc_scanner',
        prefix: 'scan_',
        temporary: temporary,
      ),
      temporary: temporary,
      gallery: gallery,
      openDocuments: ({acceptedTypeGroups = const []}) async {
        askedTypes = [
          for (final group in acceptedTypeGroups)
            ...?group.uniformTypeIdentifiers,
        ];
        return documents;
      },
    );
  });

  tearDown(() async {
    await temporary.delete(recursive: true);
    await elsewhere.delete(recursive: true);
  });

  List<PickedCopy> picked(Result<List<PickedCopy>> result) =>
      (result as Ok<List<PickedCopy>>).value;

  Future<String> original(String path) async {
    final file = await File(path).create(recursive: true);
    await file.writeAsBytes([1, 2, 3]);
    return path;
  }

  test('a galeria grava na pasta do módulo, com o prefixo dele', () async {
    final copy = picked(await picker.pickImages(PhotoSource.gallery)).single;

    expect(gallery.requests, [('${temporary.path}/doc_scanner', 'scan_')]);
    expect(copy.path, startsWith('${temporary.path}/doc_scanner/scan_'));
    expect(copy.name, 'imagem-1.jpg');
    expect(File(copy.path).readAsBytesSync(), [7]);
  });

  test(
    'os Arquivos copiam para a pasta do módulo, sem tocar no original',
    () async {
      documents = [XFile(await original('${elsewhere.path}/recibo.png'))];
      final progress = <(int, int)>[];

      final copy = picked(
        await picker.pickImages(
          PhotoSource.files,
          onProgress: (completed, total) => progress.add((completed, total)),
        ),
      ).single;

      expect(askedTypes, [
        'public.jpeg',
        'public.png',
        'public.heic',
        'public.heif',
      ]);
      expect(copy.path, startsWith('${temporary.path}/doc_scanner/scan_'));
      expect(copy.name, 'recibo.png');
      expect(File(copy.path).readAsBytesSync(), [1, 2, 3]);
      expect(File(documents.single.path).existsSync(), isTrue);
      expect(progress.last, (3, 3));
    },
  );

  test('a mensagem do erro do iOS não passa adiante', () async {
    gallery.error = PlatformException(
      code: 'failed',
      message: '/caminho/ficticio.jpg',
    );

    final result = await picker.pickImages(PhotoSource.gallery);

    expect((result as Err<List<PickedCopy>>).failure, isA<PickFailed>());
  });

  test('cancelamento já feito não abre o seletor', () async {
    final result = await picker.pickImages(
      PhotoSource.gallery,
      cancellation: PickCancellation(
        isCancelled: () => true,
        whenCancelled: Future.value(),
      ),
    );

    expect((result as Err<List<PickedCopy>>).failure, isA<PickCancelled>());
    expect(gallery.requests, isEmpty);
  });

  test('descartar apaga só o que está na pasta do módulo', () async {
    final copy = picked(await picker.pickImages(PhotoSource.gallery)).single;
    final outside = await original('${elsewhere.path}/scan_original.jpg');

    await picker.discard([copy.path, outside]);

    expect(File(copy.path).existsSync(), isFalse);
    expect(File(outside).existsSync(), isTrue);
  });
}

/// A ponte com o seletor de fotos: grava uma foto na pasta pedida.
class _FakeGallery extends Fake implements PhotoPickerApi {
  final requests = <(String, String)>[];
  PlatformException? error;

  @override
  Future<List<String>> pickPhotos(String folder, String prefix) async {
    requests.add((folder, prefix));
    if (error case final error?) throw error;
    final path = '$folder/${prefix}foto.jpg';
    File(path).writeAsBytesSync([7]);
    return [path];
  }
}
