import 'dart:io';

import 'package:app/core/files/temporary_files.dart';
import 'package:app/features/doc_scanner/data/camera/apple_document_camera.dart';
import 'package:app/features/doc_scanner/data/scanner.g.dart';
import 'package:app/features/doc_scanner/domain/document_camera.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/results.dart';

/// A ponte com o Swift, sem o iOS.
class _FakeApi implements DocumentCameraApi {
  List<String> paths = const [];
  PlatformException? error;
  final requests = <({String folder, String prefix})>[];

  @override
  Future<List<String>> scan(String folder, String prefix) async {
    requests.add((folder: folder, prefix: prefix));
    final error = this.error;
    if (error != null) throw error;
    return paths;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A pasta temporária com o disco cheio.
class _FullDisk extends TemporaryFiles {
  _FullDisk() : super('doc_scanner', prefix: 'scan_');

  @override
  Future<String> newFilePath(String extension) async =>
      throw const FileSystemException('', '', OSError('', 28));
}

void main() {
  late Directory temporary;
  late _FakeApi api;
  late AppleDocumentCamera camera;

  setUp(() {
    temporary = Directory.systemTemp.createTempSync('scanner_test');
    api = _FakeApi();
    camera = AppleDocumentCamera(
      files: scanTemporaryFiles(temporary: temporary),
      api: api,
    );
  });

  tearDown(() => temporary.deleteSync(recursive: true));

  test('pede as páginas na pasta doc_scanner, já criada', () async {
    api.paths = ['/ficticio/scan_1.jpg', '/ficticio/scan_2.jpg'];

    expect(ok(await camera.scan()), api.paths);
    expect(api.requests.single, (
      folder: '${temporary.path}/doc_scanner',
      prefix: 'scan_',
    ));
    expect(Directory(api.requests.single.folder).existsSync(), isTrue);
  });

  test('desistir devolve a lista vazia', () async {
    expect(ok(await camera.scan()), isEmpty);
  });

  test('devolve mais páginas do que cabem na sessão, sem cortar', () async {
    api.paths = [for (var i = 0; i < 101; i++) '/ficticio/scan_$i.jpg'];

    expect(ok(await camera.scan()), hasLength(101));
  });

  for (final (code, failure) in [
    ('unavailable', isA<ScanCameraUnavailable>()),
    ('permission-denied', isA<ScanPermissionDenied>()),
    ('out-of-space', isA<ScanOutOfSpace>()),
    ('busy', isA<ScanOperationFailed>()),
    ('failed', isA<ScanOperationFailed>()),
    ('channel-error', isA<ScanOperationFailed>()),
  ]) {
    test('o código $code vira falha tipada', () async {
      api.error = PlatformException(code: code, message: '/caminho/ficticio');

      expect(err(await camera.scan()), failure);
    });
  }

  test('sem espaço para criar a pasta, avisa que falta espaço', () async {
    final camera = AppleDocumentCamera(files: _FullDisk(), api: api);

    expect(err(await camera.scan()), isA<ScanOutOfSpace>());
    expect(api.requests, isEmpty);
  });

  test('sem poder criar a pasta, falha sem abrir a câmera', () async {
    // Um arquivo no lugar da pasta.
    File('${temporary.path}/doc_scanner').createSync();

    expect(err(await camera.scan()), isA<ScanOperationFailed>());
    expect(api.requests, isEmpty);
  });
}
