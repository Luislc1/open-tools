import 'package:app/core/result.dart';
import 'package:app/features/pdf_tools/data/reader/apple_pdf_reader.dart';
import 'package:app/features/pdf_tools/data/reader/pdf.g.dart';
import 'package:app/features/pdf_tools/domain/pdf_reader.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _file = PickedFile(path: '/temporario/a b ção.pdf', name: 'exemplo.pdf');

PdfDocumentInfo _info({
  int pageCount = 3,
  bool signed = false,
  bool form = false,
  bool bookmarks = false,
  bool internalLinks = false,
}) => PdfDocumentInfo(
  pageCount: pageCount,
  sizeInBytes: 2048,
  signed: signed,
  form: form,
  bookmarks: bookmarks,
  internalLinks: internalLinks,
);

final class _FakeApi extends PdfReaderApi {
  PdfDocumentInfo info = _info();
  Object? error;
  final reads = <(String, int)>[];
  final thumbnails = <(String, int, int)>[];

  @override
  Future<PdfDocumentInfo> read(String path, int maxPages) async {
    reads.add((path, maxPages));
    if (error case final error?) throw error;
    return info;
  }

  @override
  Future<Uint8List> thumbnail(String path, int pageNumber, int maxSide) async {
    thumbnails.add((path, pageNumber, maxSide));
    if (error case final error?) throw error;
    return Uint8List.fromList([pageNumber]);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeApi api;
  late ApplePdfReader reader;

  setUp(() {
    api = _FakeApi();
    reader = ApplePdfReader(api: api);
  });

  Future<PdfFailure> readFailure() async =>
      (await reader.read(_file) as Err<PdfSource>).failure as PdfFailure;

  PdfSource source() => PdfSource(file: _file, pageCount: 3, sizeInBytes: 1);

  group('read', () {
    test('devolve páginas, tamanho e o arquivo escolhido', () async {
      final value = (await reader.read(_file) as Ok<PdfSource>).value;

      expect(value.file, same(_file));
      expect(value.pageCount, 3);
      expect(value.sizeInBytes, 2048);
      expect(value.features, isEmpty);
      expect(api.reads, [(_file.path, PdfSource.maxPageCount)]);
    });

    final features = {
      PdfFeature.signature: _info(signed: true),
      PdfFeature.form: _info(form: true),
      PdfFeature.bookmarks: _info(bookmarks: true),
      PdfFeature.links: _info(internalLinks: true),
    };
    for (final MapEntry(key: feature, value: info) in features.entries) {
      test('informa $feature', () async {
        api.info = info;

        final value = (await reader.read(_file) as Ok<PdfSource>).value;

        expect(value.features, {feature});
      });
    }

    final codes = <String, Matcher>{
      'password': isA<PdfPasswordProtected>(),
      'restricted': isA<PdfRestricted>(),
      'corrupted': isA<PdfCorrupted>(),
      'too-many-pages': isA<PdfTooManyPages>(),
      'out-of-memory': isA<PdfOutOfMemory>(),
      'failed': isA<PdfOperationFailed>(),
      'channel-error': isA<PdfOperationFailed>(),
    };
    for (final MapEntry(key: code, value: matcher) in codes.entries) {
      test('converte o erro $code em falha', () async {
        api.error = PlatformException(code: code);

        expect(await readFailure(), matcher);
      });
    }

    test('aceita o limite de páginas e recusa uma a mais', () async {
      api.info = _info(pageCount: PdfSource.maxPageCount);
      expect(await reader.read(_file), isA<Ok<PdfSource>>());

      api.info = _info(pageCount: PdfSource.maxPageCount + 1);
      expect(
        await readFailure(),
        isA<PdfTooManyPages>().having(
          (f) => f.maxPages,
          'maxPages',
          PdfSource.maxPageCount,
        ),
      );
    });

    test('sem páginas é corrompido', () async {
      api.info = _info(pageCount: 0);

      expect(await readFailure(), isA<PdfCorrupted>());
    });

    test('um Error da ponte não derruba o app', () async {
      api.error = StateError('x');

      expect(await readFailure(), isA<PdfOperationFailed>());
    });

    test('sem o lado nativo registrado é falha', () async {
      final result = await ApplePdfReader().read(_file);

      expect((result as Err<PdfSource>).failure, isA<PdfOperationFailed>());
    });
  });

  group('thumbnail', () {
    test('devolve o PNG da página pedida', () async {
      final result = await reader.thumbnail(
        source(),
        pageNumber: 2,
        maxSide: 300,
      );

      expect((result as Ok<Uint8List>).value, [2]);
      expect(api.thumbnails, [(_file.path, 2, 300)]);
    });

    test('limita o maior lado', () async {
      await reader.thumbnail(source(), pageNumber: 1, maxSide: 100000);

      expect(api.thumbnails.single.$3, ApplePdfReader.maxThumbnailSide);
    });

    test('página ou lado fora do intervalo é erro de programação', () async {
      for (final (page, side) in [(0, 100), (4, 100), (1, 0), (1, -1)]) {
        await expectLater(
          reader.thumbnail(source(), pageNumber: page, maxSide: side),
          throwsRangeError,
          reason: '$page $side',
        );
      }
      expect(api.thumbnails, isEmpty);
    });

    final codes = <String, Matcher>{
      'corrupted': isA<PdfCorrupted>(),
      'out-of-memory': isA<PdfOutOfMemory>(),
      // Fora das falhas do contrato: o arquivo mudou depois da leitura.
      'password': isA<PdfOperationFailed>(),
      'failed': isA<PdfOperationFailed>(),
    };
    for (final MapEntry(key: code, value: matcher) in codes.entries) {
      test('converte o erro $code em falha', () async {
        api.error = PlatformException(code: code);

        final result = await reader.thumbnail(
          source(),
          pageNumber: 1,
          maxSide: 100,
        );

        expect((result as Err<Uint8List>).failure, matcher);
      });
    }

    test('um Error da ponte não derruba o app', () async {
      api.error = StateError('x');

      final result = await reader.thumbnail(
        source(),
        pageNumber: 1,
        maxSide: 100,
      );

      expect((result as Err<Uint8List>).failure, isA<PdfOperationFailed>());
    });
  });
}
