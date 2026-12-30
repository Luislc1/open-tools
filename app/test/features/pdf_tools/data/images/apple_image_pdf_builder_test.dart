import 'dart:io';

import 'package:app/core/result.dart';
import 'package:app/features/pdf_tools/data/files/pdf_temporary_files.dart';
import 'package:app/features/pdf_tools/data/images/apple_image_pdf_builder.dart';
import 'package:app/features/pdf_tools/data/reader/pdf.g.dart';
import 'package:app/features/pdf_tools/domain/image_pdf_builder.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _file = PickedFile(path: 'foto', name: 'ferias.heic');

ImagePageLayout _page(String path, {int orientation = 1}) => ImagePageLayout.of(
  PdfImage(
    file: PickedFile(path: path, name: '$path.jpg'),
    pixelWidth: 400,
    pixelHeight: 200,
    exifOrientation: orientation,
  ),
  ImagePageSize.image,
);

/// Cria o arquivo em [begin], para os testes conferirem o descarte.
final class _FakeApi extends PdfImageApi {
  final calls = <String>[];
  final placements = <PdfImagePlacement>[];
  final spare = <int>[];

  PdfImageHeader header = PdfImageHeader(
    pixelWidth: 40,
    pixelHeight: 20,
    exifOrientation: 6,
  );

  /// Chamado no começo de cada pedido. Pode lançar.
  void Function(String call)? onCall;
  final _files = <int, String>{};

  void _call(String name, [String argument = '']) {
    calls.add('$name $argument'.trim());
    onCall?.call(name);
  }

  @override
  Future<PdfImageHeader> inspect(String path) async {
    _call('inspect', path);
    return header;
  }

  @override
  Future<void> begin(int job, String path) async {
    _files[job] = path;
    await File(path).writeAsString('parcial');
    _call('begin');
  }

  @override
  Future<void> addImage(
    int job,
    String imagePath,
    PdfImagePlacement placement,
    int spareBytes,
  ) async {
    placements.add(placement);
    spare.add(spareBytes);
    _call('add', imagePath);
  }

  @override
  Future<void> finish(int job) async => _call('finish');

  @override
  Future<void> discard(int job) async => _call('discard');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory temporary;
  late _FakeApi api;
  late AppleImagePdfBuilder builder;
  late List<String> progress;

  setUp(() async {
    temporary = await Directory.systemTemp.createTemp('image_pdf_');
    api = _FakeApi();
    builder = AppleImagePdfBuilder(
      files: PdfTemporaryFiles(temporary: temporary),
      api: api,
    );
    progress = [];
  });

  tearDown(() => temporary.delete(recursive: true));

  List<String> files() => [
    for (final entry in temporary.listSync(recursive: true))
      if (entry is File) entry.path,
  ];

  T ok<T>(Result<T> result) => (result as Ok<T>).value;
  Object failure<T>(Result<T> result) => (result as Err<T>).failure;

  Future<Result<PdfOutput>> build({PdfCancellation? cancellation}) =>
      builder.build(
        [_page('a'), _page('b', orientation: 6)],
        name: 'Fotos: final',
        cancellation: cancellation,
        onProgress: (value) => progress.add(switch (value) {
          PdfProcessing(:final completed, :final total) => '$completed/$total',
          PdfSaving() => 'gravando',
        }),
      );

  test('inspeciona com o tamanho como está gravado', () async {
    final image = ok(await builder.inspect(_file));

    expect(image.file, _file);
    expect((image.pixelWidth, image.pixelHeight), (40, 20));
    expect((image.width, image.height), (20, 40));
  });

  test('aceita o limite de pixels e recusa o que passa dele', () async {
    api.header = PdfImageHeader(
      pixelWidth: 10000,
      pixelHeight: 10000,
      exifOrientation: 1,
    );
    expect(await builder.inspect(_file), isA<Ok<PdfImage>>());

    api.header.pixelHeight = 10001;
    expect(
      failure(await builder.inspect(_file)),
      isA<PdfUnsupportedImage>()
          .having((f) => f.reason, 'reason', UnsupportedImageReason.tooLarge)
          .having((f) => f.name, 'name', 'ferias.heic'),
    );
  });

  test('converte as recusas da inspeção', () async {
    for (final (code, reason) in [
      ('unsupported-format', UnsupportedImageReason.unsupportedFormat),
      ('unreadable', UnsupportedImageReason.unreadable),
    ]) {
      api.onCall = (_) => throw PlatformException(code: code);

      expect(
        failure(await builder.inspect(_file)),
        isA<PdfUnsupportedImage>().having((f) => f.reason, 'reason', reason),
      );
    }
    api.onCall = (_) => throw PlatformException(code: 'out-of-memory');
    expect(failure(await builder.inspect(_file)), isA<PdfOutOfMemory>());
    api.onCall = (_) => throw PlatformException(code: 'failed');
    expect(failure(await builder.inspect(_file)), isA<PdfOperationFailed>());
    api.onCall = (_) => throw StateError('x');
    expect(failure(await builder.inspect(_file)), isA<PdfOperationFailed>());
  });

  test('uma página por imagem, na ordem, com andamento', () async {
    final output = ok(await build());

    expect(api.calls, ['begin', 'add a', 'add b', 'finish']);
    expect(progress, ['0/2', '1/2', '2/2', 'gravando']);
    expect(output.name, 'Fotos_ final.pdf');
    expect(files(), [output.path]);
    expect(output.path, endsWith('.pdf'));
    expect(output.path, isNot(contains('Fotos')));
    expect(api.spare, everyElement(AppleImagePdfBuilder.spaceMargin));
    final turned = api.placements.last;
    expect((turned.pageWidth, turned.pageHeight), (200, 400));
    expect((turned.left, turned.top), (0, 0));
    expect((turned.width, turned.height), (200, 400));
    expect(turned.exifOrientation, 6);
  });

  test('sem imagem é erro de programação', () {
    expect(() => builder.build([], name: 'x'), throwsArgumentError);
  });

  test('converte os erros, diz a imagem e não deixa arquivo', () async {
    final cases = <String, Type>{
      'unreadable': PdfUnsupportedImage,
      'unsupported-format': PdfUnsupportedImage,
      'too-large': PdfUnsupportedImage,
      'out-of-space': PdfOutOfSpace,
      'out-of-memory': PdfOutOfMemory,
      'failed': PdfOperationFailed,
    };
    for (final MapEntry(key: code, value: type) in cases.entries) {
      api = _FakeApi();
      var added = 0;
      api.onCall = (call) {
        if (call == 'add' && ++added == 2) throw PlatformException(code: code);
      };
      builder = AppleImagePdfBuilder(
        files: PdfTemporaryFiles(temporary: temporary),
        api: api,
      );

      final result = failure(await build());

      expect(result.runtimeType, type, reason: code);
      if (result case PdfUnsupportedImage(:final name, :final reason)) {
        expect(name, 'b.jpg');
        expect(
          reason,
          code == 'too-large'
              ? UnsupportedImageReason.tooLarge
              : UnsupportedImageReason.unreadable,
        );
      }
      expect(api.calls.last, 'discard', reason: code);
      expect(files(), isEmpty, reason: code);
    }
  });

  test('cancelado antes de começar, nada é processado', () async {
    final result = await build(cancellation: PdfCancellation()..cancel());

    expect(failure(result), isA<PdfCancelled>());
    expect(api.calls, isEmpty);
    expect(progress, isEmpty);
  });

  test('cancelado no meio, para na imagem seguinte', () async {
    final cancellation = PdfCancellation();
    api.onCall = (call) {
      if (call == 'add') cancellation.cancel();
    };

    expect(
      failure(await build(cancellation: cancellation)),
      isA<PdfCancelled>(),
    );
    expect(api.calls, ['begin', 'add a', 'discard']);
    expect(progress, ['0/2']);
    expect(files(), isEmpty);
  });

  test('cancelado na gravação final, descarta o resultado', () async {
    final cancellation = PdfCancellation();
    api.onCall = (call) {
      if (call == 'finish') cancellation.cancel();
    };

    expect(
      failure(await build(cancellation: cancellation)),
      isA<PdfCancelled>(),
    );
    expect(progress.last, 'gravando');
    expect(files(), isEmpty);
  });

  test('falha na gravação final não deixa arquivo', () async {
    api.onCall = (call) {
      if (call == 'finish') throw PlatformException(code: 'out-of-space');
    };

    expect(failure(await build()), isA<PdfOutOfSpace>());
    expect(files(), isEmpty);
  });
}
