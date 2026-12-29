import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:app/core/result.dart';
import 'package:app/features/qr_generator/data/export/png_writer.dart';
import 'package:app/features/qr_generator/data/export/qr_file_exporter.dart';
import 'package:app/features/qr_generator/domain/qr_exporter.dart';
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

    for (final (name, bytes) in [
      ('não é imagem', Uint8List.fromList([1, 2, 3])),
      ('GIF', Uint8List.fromList('GIF89a\x01\x00\x01\x00'.codeUnits)),
      ('PNG cortado', Uint8List.sublistView(valid, 0, 20)),
      (
        'bytes demais',
        Uint8List(20 * 1024 * 1024 + 1)..setRange(0, valid.length, valid),
      ),
      ('lado grande demais', png(12001, 1)),
      ('pixels demais', png(12000, 4200)),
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
      File('${directory.path}/outro.txt').writeAsStringSync('fica');

      ok(await exporter.deleteExportedFiles());

      expect(names(), ['outro.txt']);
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
  Future<FileSystemEntity> delete({bool recursive = false}) =>
      Zone.root.run(() => _real.delete());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
