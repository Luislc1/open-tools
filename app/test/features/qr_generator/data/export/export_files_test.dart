import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:app/core/result.dart';
import 'package:app/features/qr_generator/data/export/png_writer.dart';
import 'package:app/features/qr_generator/data/export/qr_file_exporter.dart';
import 'package:app/features/qr_generator/domain/qr_exporter.dart';
import 'package:app/features/qr_generator/domain/qr_matrix.dart';
import 'package:app/features/qr_generator/domain/qr_style.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import '../../support/results.dart';
import 'support.dart';

void main() {
  late Directory root;
  late Directory directory;
  late QrFileExporter exporter;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('qr_files');
    directory = Directory('${root.path}/exportados');
    exporter = QrFileExporter(directory: () async => directory);
  });
  tearDown(() => root.delete(recursive: true));

  Future<Result<ExportedFile>> export({
    QrExportFormat format = QrExportFormat.png,
    LogoImage? logo,
  }) => exporter.export(
    matrix: fakeMatrix(),
    style: QrStyle(logo: logo == null ? null : ok(QrLogo.create(logo))),
    format: format,
    width: 512,
  );

  List<String> names() => directory.existsSync()
      ? [for (final f in directory.listSync()) f.uri.pathSegments.last]
      : [];

  test('cria a pasta e dá um nome genérico e único', () async {
    final first = ok(await export());
    final second = ok(await export(format: QrExportFormat.svg));
    final third = ok(await export());

    expect(first.path, startsWith('${directory.path}/'));
    expect(names(), hasLength(3));
    expect(names(), everyElement(matches(r'^qrcode-[0-9a-f]{16}\.(png|svg)$')));
    expect({first.path, second.path, third.path}, hasLength(3));
  });

  test('o PNG não leva metadados', () async {
    final file = ok(await export());

    expect(pngChunks(await File(file.path).readAsBytes()), [
      'IHDR',
      'IDAT',
      'IEND',
    ]);
  });

  group('logo recusado', () {
    Uint8List png(int width, int height) => writePng(
      width: width,
      height: height,
      row: (y) => Uint8List(width * 3),
    );
    final valid = png(4, 4);
    final gif = Uint8List.fromList([
      ...'GIF89a'.codeUnits,
      1, 0, 1, 0, 0x80, 0, 0, 0, 0, 0, 0xFF, 0xFF, 0xFF, //
      0x2C, 0, 0, 0, 0, 1, 0, 1, 0, 0, //
      2, 2, 0x44, 0x01, 0, 0x3B,
    ]);
    // Um bloco `acTL` entre o `IHDR`, que termina no byte 33, e o `IDAT`.
    final animated = Uint8List.fromList([
      ...valid.take(33),
      0, 0, 0, 8, ...'acTL'.codeUnits, //
      0, 0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0,
      ...valid.skip(33),
    ]);
    // Só o cabeçalho diz 8000 x 7000, que é o que se lê antes de decodificar.
    final hugeJpeg = jpegWithExif('x');
    final frame = [
      for (var i = 0; i < hugeJpeg.length - 1; i++)
        if (hugeJpeg[i] == 0xFF && hugeJpeg[i + 1] == 0xC0) i,
    ].single;
    ByteData.sublistView(hugeJpeg)
      ..setUint16(frame + 5, 7000)
      ..setUint16(frame + 7, 8000);

    for (final (name, bytes) in [
      ('não é imagem', Uint8List.fromList([1, 2, 3])),
      ('GIF válido dito PNG', gif),
      ('PNG animado', animated),
      ('PNG cortado', Uint8List.sublistView(valid, 0, 20)),
      (
        'bytes demais',
        Uint8List(20 * 1024 * 1024 + 1)..setRange(0, valid.length, valid),
      ),
      ('lado grande demais', png(12001, 1)),
      ('PNG acima de 16 MP', png(4001, 4000)),
      ('JPEG acima de 50 MP', hugeJpeg),
    ]) {
      for (final format in QrExportFormat.values) {
        test('$name (${format.name})', () async {
          final result = await export(
            format: format,
            logo: LogoImage(bytes: bytes, format: LogoFormat.png),
          );

          expect(err(result), isA<ExportInvalidLogo>());
          expect(names(), isEmpty);
        });
      }
    }
  });

  test('PNG de 16 MP, o limite, é aceito', () async {
    final logo = LogoImage(
      bytes: writePng(
        width: 4000,
        height: 4000,
        row: (y) => Uint8List(4000 * 3),
      ),
      format: LogoFormat.png,
    );

    ok(await export(logo: logo));
  });

  group('falha ao gravar', () {
    test('pasta que não pode ser criada', () async {
      await File(directory.path).writeAsString('ocupado');

      expect(err(await export()), isA<ExportWriteFailed>());
    });

    for (final (name, errno, failure) in [
      ('sem espaço', 28, isA<ExportOutOfSpace>()),
      ('outro erro', 5, isA<ExportWriteFailed>()),
    ]) {
      test('$name no meio da gravação não deixa sobra', () async {
        await IOOverrides.runZoned(
          () async => expect(err(await export()), failure),
          createFile: (path) => _BrokenFile(path, errno),
        );

        expect(names(), isEmpty);
      });
    }

    test('erro ao dar o nome final não deixa sobra', () async {
      await IOOverrides.runZoned(
        () async => expect(err(await export()), isA<ExportWriteFailed>()),
        createFile: (path) => _BrokenFile(path, 5, failOnRename: true),
      );

      expect(names(), isEmpty);
    });
  });

  group('apagar os arquivos exportados', () {
    test('apaga os do exportador, inclusive os incompletos', () async {
      ok(await export());
      ok(await export(format: QrExportFormat.svg));
      File('${directory.path}/qrcode-0011223344556677.png.part')
          .writeAsStringSync('metade');
      ok(await exporter.deleteExportedFiles());

      expect(names(), isEmpty);
    });

    test('não toca em arquivos que ele não cria', () async {
      const others = [
        'outro.txt',
        'qrcode-da-loja.png',
        'qrcode-0011223344556677.jpg',
        'qrcode-00112233445566.png',
        'qrcode-0011223344556677.png.bak',
        'meu-qrcode-0011223344556677.png',
      ];
      directory.createSync();
      for (final name in others) {
        File('${directory.path}/$name').writeAsStringSync('fica');
      }

      ok(await exporter.deleteExportedFiles());

      expect(names(), unorderedEquals(others));
    });

    test('uma falha não impede de apagar os demais', () async {
      directory.createSync();
      File file(String id) =>
          File('${directory.path}/qrcode-$id.png')..writeAsStringSync('x');
      final first = file('0000000000000001');
      final stuck = file('0000000000000002');
      final last = file('0000000000000003');
      final gone = File('${directory.path}/qrcode-0000000000000004.png');
      final broken = QrFileExporter(
        directory: () async =>
            _ListedDirectory([first, gone, _BrokenFile(stuck.path, 13), last]),
      );

      expect(err(await broken.deleteExportedFiles()), isA<ExportWriteFailed>());

      expect(names(), ['qrcode-0000000000000002.png']);
    });

    test('arquivo que já não existe não é falha', () async {
      final exporter = QrFileExporter(
        directory: () async => _ListedDirectory([
          File('${root.path}/qrcode-0000000000000004.png'),
        ]),
      );

      ok(await exporter.deleteExportedFiles());
    });

    test('sem a pasta, não há o que apagar', () async {
      ok(await exporter.deleteExportedFiles());

      expect(directory.existsSync(), isFalse);
    });

    test('pasta indisponível vira falha', () async {
      final broken = QrFileExporter(
        directory: () async => throw const FileSystemException('indisponível'),
      );

      expect(err(await broken.deleteExportedFiles()), isA<ExportWriteFailed>());
    });
  });

  group('descarte', () {
    test('apaga já o arquivo, e repetir não falha', () async {
      final file = ok(await export());

      await exporter.discard(file.path);
      await exporter.discard(file.path);

      expect(names(), isEmpty);
    });

    test('o entregue a outro app só sai depois do prazo', () async {
      final file = ok(await export());
      // O temporizador é disparado à mão: nada aqui depende do relógio.
      final timers = <(Duration, void Function())>[];

      runZoned(
        () => exporter.discardLater(file.path),
        zoneSpecification: ZoneSpecification(
          createTimer: (self, parent, zone, duration, callback) {
            timers.add((duration, callback));
            return parent.createTimer(zone, Duration.zero, () {});
          },
        ),
      );
      await exporter.discard(file.path);

      expect(names(), hasLength(1));
      final (duration, expire) = timers.single;
      expect(duration, exporter.sharedFileGrace);

      expire();
      while (names().isNotEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
    });

    test('ao voltar ao app, sai só o que já venceu', () async {
      var now = DateTime(2026);
      final waiting = QrFileExporter(
        directory: () async => directory,
        now: () => now,
      );
      final file = ok(await export());
      waiting.discardLater(file.path);

      now = now.add(const Duration(minutes: 9));
      await waiting.deleteExpiredFiles();
      expect(names(), hasLength(1));

      now = now.add(const Duration(minutes: 1));
      await waiting.deleteExpiredFiles();
      expect(names(), isEmpty);
    });

    test('o prazo do arquivo entregue é de 10 minutos', () {
      expect(exporter.sharedFileGrace, const Duration(minutes: 10));
    });

    test('uma exportação espera a limpeza, que não apaga o novo', () async {
      final release = Completer<void>();
      var first = true;
      final busy = QrFileExporter(
        directory: () async {
          // A limpeza, a primeira a pedir a pasta, fica parada.
          if (first) {
            first = false;
            await release.future;
          }
          return directory;
        },
      );
      final cleaning = busy.deleteExportedFiles();
      final exporting = busy.export(
        matrix: QrMatrix(size: 21, modules: List.filled(21 * 21, true)),
        style: const QrStyle(),
        format: QrExportFormat.png,
        width: 512,
      );
      // Sem esperar a limpeza, a exportação terminaria dentro deste prazo.
      await Future.any([
        exporting,
        Future<void>.delayed(const Duration(seconds: 2)),
      ]);
      release.complete();
      await cleaning;

      expect(File(ok(await exporting).path).existsSync(), isTrue);
    });

    test('não apaga o que o exportador não criou', () async {
      final other = File('${root.path}/foto.png')..writeAsStringSync('x');

      await exporter.discard(other.path);

      expect(other.existsSync(), isTrue);
    });

    test('a limpeza da abertura não apaga o que se cria em seguida', () async {
      ok(await export());

      final cleaning = exporter.deleteExportedFiles();
      final created = ok(await export());
      ok(await cleaning);

      expect(File(created.path).existsSync(), isTrue);
      expect(names(), hasLength(1));
    });
  });
}

/// Pasta que lista exatamente [entries], na ordem dada.
class _ListedDirectory implements Directory {
  _ListedDirectory(this.entries);

  final List<FileSystemEntity> entries;

  @override
  Future<bool> exists() async => true;

  @override
  Stream<FileSystemEntity> list({
    bool recursive = false,
    bool followLinks = true,
  }) => Stream.fromIterable(entries);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Arquivo que grava só a metade e falha, ou falha ao ser renomeado.
class _BrokenFile implements File {
  _BrokenFile(this.path, this.errno, {this.failOnRename = false});

  @override
  final String path;
  final int errno;
  final bool failOnRename;

  File get _real => Zone.root.run(() => File(path));

  FileSystemException get _error =>
      FileSystemException('falha simulada', path, OSError('', errno));

  @override
  Future<File> writeAsBytes(
    List<int> bytes, {
    FileMode mode = FileMode.write,
    bool flush = false,
  }) async {
    final part = failOnRename ? bytes : bytes.sublist(0, bytes.length ~/ 2);
    await Zone.root.run(() => _real.writeAsBytes(part));
    if (!failOnRename) throw _error;
    return this;
  }

  @override
  Future<File> rename(String newPath) async => throw _error;

  @override
  Future<FileSystemEntity> delete({bool recursive = false}) async {
    // Fora da gravação, este é o arquivo que o sistema não deixa apagar.
    if (errno == 13) throw _error;
    return Zone.root.run(() => _real.delete());
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
