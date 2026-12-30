import 'dart:async';
import 'dart:io';

import 'package:app/core/photos/photos.g.dart';
import 'package:app/core/result.dart';
import 'package:app/features/pdf_tools/data/files/pdf_temporary_files.dart';
import 'package:app/features/pdf_tools/data/picker/system_pdf_file_picker.dart';
import 'package:app/features/pdf_tools/domain/pdf_file_picker.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// A pasta temporária do app, onde os seletores deixam cópias.
  late Directory temporary;

  /// Fora dela: o que não pode ser movido nem apagado.
  late Directory elsewhere;

  late PdfTemporaryFiles files;
  late List<XFile> documents;
  late _FakeGallery gallery;
  late List<List<String>> askedTypes;
  Object? error;
  Completer<void>? gate;
  var opened = 0;

  setUp(() async {
    temporary = await Directory.systemTemp.createTemp('picker_tmp');
    elsewhere = await Directory.systemTemp.createTemp('picker_originais');
    files = PdfTemporaryFiles(temporary: temporary);
    documents = [];
    gallery = _FakeGallery();
    askedTypes = [];
    error = null;
    gate = null;
    opened = 0;
  });

  tearDown(() async {
    await temporary.delete(recursive: true);
    await elsewhere.delete(recursive: true);
  });

  Future<List<XFile>> answer(List<XFile> list) async {
    opened++;
    await gate?.future;
    if (error case final error?) throw error;
    return list;
  }

  SystemPdfFilePicker picker() => SystemPdfFilePicker(
    files: files,
    temporary: temporary,
    openDocuments: ({acceptedTypeGroups = const []}) {
      askedTypes.add([
        for (final group in acceptedTypeGroups)
          ...?group.uniformTypeIdentifiers,
      ]);
      return answer(documents);
    },
    gallery: gallery,
  );

  Future<XFile> file(String path, [List<int> bytes = const [1, 2, 3]]) async {
    final created = await File(path).create(recursive: true);
    await created.writeAsBytes(bytes);
    return XFile(path);
  }

  Future<XFile> inbox(String name) =>
      file('${temporary.path}/com.exemplo-Inbox/$name');

  List<String> workFiles() {
    final folder = Directory('${temporary.path}/pdf_tools');
    if (!folder.existsSync()) return [];
    return [for (final entry in folder.listSync()) entry.path];
  }

  List<PickedFile> picked(Result<List<PickedFile>> result) =>
      (result as Ok<List<PickedFile>>).value;

  Matcher fails<T extends PdfFailure>() => isA<Err<List<PickedFile>>>().having(
    (result) => result.failure,
    'failure',
    isA<T>(),
  );

  test('a cópia do seletor é movida e guarda o nome e a ordem', () async {
    documents = [await inbox('b.pdf'), await inbox('a.PDF')];
    final progress = <PdfProgress>[];

    final result = picked(await picker().pickPdfs(onProgress: progress.add));

    expect(askedTypes, [
      ['com.adobe.pdf'],
    ]);
    expect([for (final f in result) f.name], ['b.pdf', 'a.PDF']);
    for (final (index, f) in result.indexed) {
      expect(await files.contains(f.path), isTrue);
      expect(f.path, endsWith('.pdf'));
      expect(File(f.path).readAsBytesSync(), [1, 2, 3]);
      expect(File(documents[index].path).existsSync(), isFalse);
    }
    expect(
      [for (final p in progress.cast<PdfProcessing>()) p.fraction],
      [0, .5, 1],
    );
  });

  test('o original fora da pasta temporária fica intacto', () async {
    documents = [await file('${elsewhere.path}/contrato.pdf')];

    final result = picked(await picker().pickPdfs());

    expect(File(documents.single.path).readAsBytesSync(), [1, 2, 3]);
    expect(result.single.path, isNot(documents.single.path));
    expect(File(result.single.path).readAsBytesSync(), [1, 2, 3]);
  });

  test('desistir devolve lista vazia, sem andamento', () async {
    final progress = <PdfProgress>[];

    final result = await picker().pickPdfs(onProgress: progress.add);

    expect(picked(result), isEmpty);
    expect(progress, isEmpty);
    expect(workFiles(), isEmpty);
  });

  test('imagens dos arquivos pedem só JPEG, PNG e HEIC', () async {
    documents = [await inbox('foto.heic')];

    final result = picked(await picker().pickImages(ImageOrigin.files));

    expect(askedTypes.single, [
      'public.jpeg',
      'public.png',
      'public.heic',
      'public.heif',
    ]);
    expect(result.single.name, 'foto.heic');
  });

  group('galeria', () {
    Future<Result<List<PickedFile>>> pick(
      SystemPdfFilePicker subject, {
      PdfProgressListener? onProgress,
      PdfCancellation? cancellation,
    }) => subject.pickImages(
      ImageOrigin.gallery,
      onProgress: onProgress,
      cancellation: cancellation,
    );

    test('as cópias recebem nomes genéricos, na ordem', () async {
      gallery.photos = {
        'jpg': [1],
        'png': [2, 2],
        'heic': [3, 3, 3],
      };
      final progress = <PdfProgress>[];

      final result = picked(await pick(picker(), onProgress: progress.add));

      expect(gallery.folders, ['${temporary.path}/pdf_tools']);
      expect(
        [for (final f in result) f.name],
        ['imagem-1.jpg', 'imagem-2.png', 'imagem-3.heic'],
      );
      expect([
        for (final f in result) File(f.path).readAsBytesSync(),
      ], gallery.photos.values);
      expect(workFiles(), unorderedEquals([for (final f in result) f.path]));
      expect((progress.last as PdfProcessing).fraction, 1);
      expect(askedTypes, isEmpty);
    });

    test('outro formato passa como está, para quem usa conferir', () async {
      gallery.photos = {
        'gif': [4],
        'webp': [5],
        'img': [6],
      };

      final result = picked(await pick(picker()));

      expect(
        [for (final f in result) f.name],
        ['imagem-1.gif', 'imagem-2.webp', 'imagem-3.img'],
      );
      expect([
        for (final f in result) File(f.path).readAsBytesSync(),
      ], gallery.photos.values);
    });

    test('desistir devolve lista vazia, sem nada na pasta', () async {
      final progress = <PdfProgress>[];

      final result = await pick(picker(), onProgress: progress.add);

      expect(picked(result), isEmpty);
      expect(progress, isEmpty);
      expect(workFiles(), isEmpty);
    });

    test('cancelamento já feito nem abre o seletor', () async {
      final cancellation = PdfCancellation()..cancel();

      final result = await pick(picker(), cancellation: cancellation);

      expect(result, fails<PdfCancelled>());
      expect(gallery.folders, isEmpty);
    });

    test(
      'cancelar antes da resposta responde na hora e apaga depois',
      () async {
        gallery
          ..photos = {
            'jpg': [1],
          }
          ..gate = Completer();
        final cancellation = PdfCancellation();
        final progress = <PdfProgress>[];
        final subject = picker();

        final result = pick(
          subject,
          onProgress: progress.add,
          cancellation: cancellation,
        );
        while (gallery.folders.isEmpty) {
          await pumpEventQueue();
        }
        cancellation.cancel();
        expect(await result, fails<PdfCancelled>());

        gallery.gate!.complete();
        // O pedido seguinte só roda depois de o abandonado terminar.
        gallery
          ..gate = null
          ..photos = {};
        await pick(subject);
        expect(gallery.written, hasLength(1));
        expect(workFiles(), isEmpty);
        expect(progress, isEmpty);
      },
    );

    test('cancelar depois da resposta não deixa cópia', () async {
      gallery.photos = {
        'jpg': [1],
        'png': [2],
      };
      final cancellation = PdfCancellation();

      final result = await pick(
        picker(),
        cancellation: cancellation,
        onProgress: (_) => cancellation.cancel(),
      );

      expect(result, fails<PdfCancelled>());
      expect(gallery.written, hasLength(2));
      expect(gallery.cancels, 0);
      expect(workFiles(), isEmpty);
    });

    test('cancelar durante a cópia interrompe e libera a fila', () async {
      // A cópia só termina se for interrompida.
      gallery
        ..gate = Completer()
        ..copying = true;
      final cancellation = PdfCancellation();
      final subject = picker();

      final result = pick(subject, cancellation: cancellation);
      while (gallery.folders.isEmpty) {
        await pumpEventQueue();
      }
      cancellation.cancel();
      expect(await result, fails<PdfCancelled>());

      documents = [await inbox('a.pdf')];
      expect(picked(await subject.pickPdfs()).single.name, 'a.pdf');
      expect(gallery.cancels, 1);
    });

    test('cancelar enquanto a pasta é criada não abre o seletor', () async {
      final cancellation = PdfCancellation();
      final subject = picker();

      await IOOverrides.runZoned(() async {
        expect(
          await pick(subject, cancellation: cancellation),
          fails<PdfCancelled>(),
        );
        // Só roda depois de o pedido cancelado terminar.
        await subject.pickPdfs();
      }, createDirectory: _workFolder(onCreate: cancellation.cancel));

      expect(gallery.folders, isEmpty);
    });

    test('falta de espaço ao criar a pasta tem falha própria', () async {
      final subject = picker();

      final result = await IOOverrides.runZoned(
        () => pick(subject),
        createDirectory: _workFolder(
          onCreate: () =>
              throw const FileSystemException('cheio', '', OSError('', 28)),
        ),
      );

      expect(result, fails<PdfOutOfSpace>());
      expect(gallery.folders, isEmpty);
    });

    for (final (code, matcher) in [
      ('out-of-space', fails<PdfOutOfSpace>()),
      ('failed', fails<PdfOperationFailed>()),
      ('busy', fails<PdfOperationFailed>()),
    ]) {
      test('o erro $code vira falha, e a fila continua', () async {
        final subject = picker();
        gallery.error = PlatformException(code: code);

        expect(await pick(subject), matcher);
        expect(workFiles(), isEmpty);

        gallery.error = null;
        expect(picked(await pick(subject)), isEmpty);
      });
    }

    test('uma cópia que sumiu não deixa as outras', () async {
      gallery
        ..photos = {
          'jpg': [1],
        }
        ..missing = true;

      expect(await pick(picker()), fails<PdfOperationFailed>());
      expect(workFiles(), isEmpty);
    });
  });

  test('erro do plugin de documentos vira falha, e a fila continua', () async {
    final subject = picker();
    error = PlatformException(code: 'create_error');
    expect(await subject.pickPdfs(), fails<PdfOperationFailed>());

    error = null;
    expect(picked(await subject.pickPdfs()), isEmpty);
  });

  test('uma falha no meio não deixa cópia nenhuma', () async {
    documents = [await inbox('a.pdf'), XFile('${temporary.path}/sumiu.pdf')];

    expect(await picker().pickPdfs(), fails<PdfOperationFailed>());
    expect(workFiles(), isEmpty);
    expect(File(documents.first.path).existsSync(), isFalse);
  });

  test('falta de espaço na cópia tem falha própria', () async {
    documents = [await file('${elsewhere.path}/a.pdf')];
    final subject = picker();

    final result = await IOOverrides.runZoned(
      () => subject.pickPdfs(),
      createFile: (path) => path.contains('/pdf_tools/')
          ? _FullDiskFile(path)
          : Zone.root.run(() => File(path)),
    );

    expect(result, fails<PdfOutOfSpace>());
    expect(File(documents.single.path).existsSync(), isTrue);
  });

  test('cancelamento já feito nem abre o seletor', () async {
    final cancellation = PdfCancellation()..cancel();

    final result = await picker().pickPdfs(cancellation: cancellation);

    expect(result, fails<PdfCancelled>());
    expect(opened, 0);
  });

  test(
    'cancelar com o seletor aberto responde na hora e apaga depois',
    () async {
      documents = [await inbox('a.pdf')];
      gate = Completer();
      final cancellation = PdfCancellation();
      final progress = <PdfProgress>[];
      final subject = picker();

      final result = subject.pickPdfs(
        onProgress: progress.add,
        cancellation: cancellation,
      );
      await pumpEventQueue();
      cancellation.cancel();
      expect(await result, fails<PdfCancelled>());

      gate!.complete();
      gate = null;
      final abandoned = documents.single;
      documents = [];
      // O pedido seguinte só roda depois de o abandonado terminar.
      await subject.pickPdfs();
      expect(File(abandoned.path).existsSync(), isFalse);
      expect(workFiles(), isEmpty);
      expect(progress, isEmpty);
    },
  );

  test('cancelar no meio da cópia grande apaga o que foi copiado', () async {
    final bytes = List.filled(1024 * 1024, 7);
    documents = [await file('${elsewhere.path}/grande.pdf', bytes)];
    final cancellation = PdfCancellation();
    final fractions = <double>[];

    final result = await picker().pickPdfs(
      cancellation: cancellation,
      onProgress: (progress) {
        fractions.add((progress as PdfProcessing).fraction);
        if (fractions.length == 2) cancellation.cancel();
      },
    );

    expect(result, fails<PdfCancelled>());
    expect(fractions, hasLength(2));
    expect(fractions.last, inExclusiveRange(0, 1));
    expect(workFiles(), isEmpty);
    expect(File(documents.single.path).lengthSync(), bytes.length);
  });

  test('cancelar depois do último andamento não entrega cópias', () async {
    documents = [await inbox('a.pdf'), await inbox('b.pdf')];
    final cancellation = PdfCancellation();

    final result = await picker().pickPdfs(
      cancellation: cancellation,
      onProgress: (progress) {
        // No evento seguinte, já com o último arquivo trazido.
        if ((progress as PdfProcessing).fraction == 1) {
          Timer.run(cancellation.cancel);
        }
      },
    );

    expect(result, fails<PdfCancelled>());
    expect(workFiles(), isEmpty);
    for (final document in documents) {
      expect(File(document.path).existsSync(), isFalse);
    }
  });

  test('cancelar para a cópia no bloco seguinte', () async {
    documents = [
      await file('${elsewhere.path}/grande.pdf', List.filled(1024 * 1024, 7)),
    ];
    final cancellation = PdfCancellation();
    var writes = 0;
    final subject = picker();

    await IOOverrides.runZoned(
      () => subject.pickPdfs(
        cancellation: cancellation,
        onProgress: (progress) {
          if ((progress as PdfProcessing).completed > 0) cancellation.cancel();
        },
      ),
      createFile: (path) {
        final real = Zone.root.run(() => File(path));
        return path.contains('/pdf_tools/')
            ? _CountingFile(real, () => writes++)
            : real;
      },
    );

    expect(writes, 1);
    expect(workFiles(), isEmpty);
  });

  test('a pasta vizinha da temporária não é tratada como temporária', () async {
    final neighbor = Directory('${temporary.path}X');
    addTearDown(() => neighbor.delete(recursive: true));
    documents = [await file('${neighbor.path}/original.pdf')];

    final result = picked(await picker().pickPdfs());

    expect(File(documents.single.path).existsSync(), isTrue);
    expect(result.single.path, isNot(documents.single.path));
  });

  test('descartar apaga só as cópias do módulo', () async {
    documents = [await inbox('a.pdf')];
    final subject = picker();
    final result = picked(await subject.pickPdfs());
    final original = await file('${elsewhere.path}/pdf_original.pdf');

    await subject.discard([
      ...result,
      PickedFile(path: original.path, name: 'pdf_original.pdf'),
    ]);

    expect(workFiles(), isEmpty);
    expect(File(original.path).existsSync(), isTrue);
  });

  test('a abertura apaga a pasta e o que os seletores deixaram', () async {
    final work = await files.newFilePath('pdf');
    await file(work);
    final left = await inbox('a.pdf');
    final others = [
      await file('${temporary.path}/qr_export/codigo.png'),
      // Do logo do QR Code, que segue no `image_picker`.
      await file('${temporary.path}/image_picker_X.jpg'),
    ];

    await picker().cleanUp();

    expect(File(left.path).existsSync(), isFalse);
    expect(File(work).existsSync(), isFalse);
    for (final other in others) {
      expect(File(other.path).existsSync(), isTrue);
    }
  });
}

/// A ponte com o seletor de fotos: grava uma cópia de cada foto na pasta
/// pedida, como o Swift faz.
class _FakeGallery extends Fake implements PhotoPickerApi {
  /// Extensão e conteúdo de cada foto escolhida.
  Map<String, List<int>> photos = {};
  PlatformException? error;
  Completer<void>? gate;

  /// Devolve também um caminho sem arquivo.
  bool missing = false;

  /// O pedido está copiando, e o cancelamento o interrompe. Com o seletor
  /// aberto, o Swift não responde.
  bool copying = false;
  int cancels = 0;

  final folders = <String>[];
  final written = <String>[];

  @override
  Future<void> cancelPickPhotos() async {
    cancels++;
    if (copying) gate!.completeError(PlatformException(code: 'cancelled'));
  }

  @override
  Future<List<String>> pickPhotos(String folder, String prefix) async {
    folders.add(folder);
    final chosen = photos;
    await gate?.future;
    if (error case final error?) throw error;
    final paths = <String>[];
    for (final MapEntry(key: extension, value: bytes) in chosen.entries) {
      final path = '$folder/${prefix}foto_${written.length}.$extension';
      File(path).writeAsBytesSync(bytes);
      written.add(path);
      paths.add(path);
    }
    return [...paths, if (missing) '$folder/pdf_sumiu.jpg'];
  }
}

/// Faz [onCreate] quando a pasta do PDF é criada.
Directory Function(String) _workFolder({required void Function() onCreate}) =>
    (path) {
      final real = Zone.root.run(() => Directory(path));
      return path.endsWith('/pdf_tools') ? _Folder(real, onCreate) : real;
    };

class _Folder extends Fake implements Directory {
  _Folder(this._directory, this._onCreate);

  final Directory _directory;
  final void Function() _onCreate;

  @override
  String get path => _directory.path;

  @override
  Future<Directory> create({bool recursive = false}) async {
    _onCreate();
    return Zone.root.run(() => _directory.create(recursive: recursive));
  }
}

/// Um destino que conta os blocos gravados.
class _CountingFile extends Fake implements File {
  _CountingFile(this._file, this._onWrite);

  final File _file;
  final void Function() _onWrite;

  @override
  String get path => _file.path;

  @override
  Future<RandomAccessFile> open({FileMode mode = FileMode.read}) async =>
      _CountingAccess(await _file.open(mode: mode), _onWrite);

  @override
  Future<File> delete({bool recursive = false}) async {
    await _file.delete(recursive: recursive);
    return this;
  }
}

class _CountingAccess extends Fake implements RandomAccessFile {
  _CountingAccess(this._access, this._onWrite);

  final RandomAccessFile _access;
  final void Function() _onWrite;

  @override
  Future<RandomAccessFile> writeFrom(
    List<int> buffer, [
    int start = 0,
    int? end,
  ]) async {
    _onWrite();
    await _access.writeFrom(buffer, start, end);
    return this;
  }

  @override
  Future<void> close() => _access.close();
}

/// Um destino em um aparelho sem espaço.
class _FullDiskFile extends Fake implements File {
  _FullDiskFile(this.path);

  @override
  final String path;

  @override
  Future<RandomAccessFile> open({FileMode mode = FileMode.read}) async =>
      throw FileSystemException('cheio', path, const OSError('', 28));

  @override
  Future<File> delete({bool recursive = false}) async =>
      throw PathNotFoundException(path, const OSError('', 2));
}
