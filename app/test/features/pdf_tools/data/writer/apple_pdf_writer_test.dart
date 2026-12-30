import 'dart:io';

import 'package:app/core/result.dart';
import 'package:app/features/pdf_tools/data/files/pdf_temporary_files.dart';
import 'package:app/features/pdf_tools/data/reader/pdf.g.dart';
import 'package:app/features/pdf_tools/data/writer/apple_pdf_writer.dart';
import 'package:app/features/pdf_tools/domain/pdf_writer.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

PdfSource _source(String path, {int pages = 3, int size = 1000}) => PdfSource(
  file: PickedFile(path: path, name: 'exemplo.pdf'),
  pageCount: pages,
  sizeInBytes: size,
);

/// Grava um arquivo de verdade em [save], para os testes conferirem o descarte.
final class _FakeApi extends PdfWriterApi {
  final calls = <String>[];
  final required = <int>[];

  /// Chamado no começo de cada pedido, com o nome e a ordem dele entre os de
  /// mesmo nome. Pode lançar.
  void Function(String call, int count)? onCall;
  final _counts = <String, int>{};

  void _call(String name, String description) {
    calls.add(description);
    onCall?.call(name, _counts.update(name, (n) => n + 1, ifAbsent: () => 1));
  }

  @override
  Future<void> load(int job, String path, List<PdfPageChoice> pages) async {
    final chosen = [
      for (final page in pages) '${page.index}.${page.quarterTurns}',
    ];
    _call('load', 'load $path $chosen');
  }

  @override
  Future<void> append(int job, String path) async =>
      _call('append', 'append $path');

  @override
  Future<void> save(int job, String path, int requiredBytes) async {
    required.add(requiredBytes);
    await File(path).writeAsString('parcial');
    _call('save', 'save');
  }

  @override
  Future<void> discard(int job) async => _call('discard', 'discard');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory temporary;
  late _FakeApi api;
  late ApplePdfWriter writer;
  late List<String> progress;

  setUp(() async {
    temporary = await Directory.systemTemp.createTemp('pdf_writer_test_');
    api = _FakeApi();
    writer = ApplePdfWriter(
      files: PdfTemporaryFiles(temporary: temporary),
      api: api,
    );
    progress = [];
  });

  tearDown(() => temporary.delete(recursive: true));

  void listen(PdfProgress value) => progress.add(switch (value) {
    PdfProcessing(:final completed, :final total) => '$completed/$total',
    PdfSaving() => 'gravando',
  });

  List<String> files() => [
    for (final entry in temporary.listSync(recursive: true))
      if (entry is File) entry.path,
  ];

  T ok<T>(Result<T> result) => (result as Ok<T>).value;
  Object failure<T>(Result<T> result) => (result as Err<T>).failure;

  Future<Result<PdfOutput>> merge({PdfCancellation? cancellation}) =>
      writer.merge(
        [_source('a'), _source('b', size: 500), _source('c')],
        name: 'Junto: final',
        onProgress: listen,
        cancellation: cancellation,
      );

  Future<Result<List<PdfOutput>>> split({PdfCancellation? cancellation}) =>
      writer.split(
        _source('a'),
        ok(SplitPlan.byRanges('2-3, 1, 1-2', pageCount: 3)),
        name: 'parte',
        onProgress: listen,
        cancellation: cancellation,
      );

  test('une na ordem da lista, com andamento e nome limpo', () async {
    final output = ok(await merge());

    expect(api.calls, ['load a []', 'append b', 'append c', 'save']);
    expect(api.required, [2500 + ApplePdfWriter.spaceMargin]);
    expect(progress, ['0/3', '1/3', '2/3', '3/3', 'gravando']);
    expect(output.name, 'Junto_ final.pdf');
    expect(files(), [output.path]);
    expect(output.path, endsWith('.pdf'));
    expect(output.path, isNot(contains('Junto')));
  });

  test('unir menos de dois é erro de programação', () {
    expect(() => writer.merge([_source('a')], name: 'x'), throwsArgumentError);
  });

  test('divide com um arquivo por intervalo e nomes em ordem', () async {
    final outputs = ok(await split());

    expect(api.calls, [
      'load a [1.0, 2.0]',
      'save',
      'load a [0.0]',
      'save',
      'load a [0.0, 1.0]',
      'save',
    ]);
    expect(
      [for (final output in outputs) output.name],
      ['parte-01.pdf', 'parte-02.pdf', 'parte-03.pdf'],
    );
    expect(files().toSet(), {for (final output in outputs) output.path});
    expect(progress, ['0/3', '1/3', '2/3', '3/3', 'gravando']);
  });

  test('organiza com a ordem e os giros do plano', () async {
    final plan = ok(
      PagePlan(3).move(2, 0).rotate({1}, quarterTurns: -1).remove({2}),
    );

    final output = ok(
      await writer.organize(
        _source('a'),
        plan,
        name: 'novo',
        onProgress: listen,
      ),
    );

    expect(api.calls, ['load a [2.0, 0.3]', 'save']);
    expect(progress, ['0/1', '1/1', 'gravando']);
    expect(output.name, 'novo.pdf');
  });

  test('converte os erros do lado nativo e não deixa arquivo', () async {
    final cases = <String, Type>{
      'corrupted': PdfCorrupted,
      'out-of-space': PdfOutOfSpace,
      'failed': PdfOperationFailed,
      'outro': PdfOperationFailed,
    };
    for (final MapEntry(key: code, value: type) in cases.entries) {
      api = _FakeApi()
        ..onCall = (call, count) {
          if (call == 'save' && count == 2) throw PlatformException(code: code);
        };
      writer = ApplePdfWriter(
        files: PdfTemporaryFiles(temporary: temporary),
        api: api,
      );

      expect(failure(await split()).runtimeType, type, reason: code);
      expect(files(), isEmpty, reason: code);
      expect(api.calls.last, 'discard', reason: code);
    }
  });

  test('erro que não é da ponte também vira falha', () async {
    api.onCall = (call, _) {
      if (call == 'load') throw StateError('x');
    };

    expect(failure(await merge()), isA<PdfOperationFailed>());
    expect(files(), isEmpty);
  });

  test('cancelado antes de começar, nada é processado', () async {
    final result = await merge(cancellation: PdfCancellation()..cancel());

    expect(failure(result), isA<PdfCancelled>());
    expect(api.calls, isEmpty);
    expect(progress, isEmpty);
  });

  test('cancelado no meio, para no passo seguinte', () async {
    final cancellation = PdfCancellation();
    api.onCall = (call, _) {
      if (call == 'append') cancellation.cancel();
    };

    expect(
      failure(await merge(cancellation: cancellation)),
      isA<PdfCancelled>(),
    );
    expect(api.calls, ['load a []', 'append b', 'discard']);
    expect(progress, ['0/3', '1/3']);
    expect(files(), isEmpty);
  });

  test('cancelado na gravação final, apaga tudo o que gravou', () async {
    final cancellation = PdfCancellation();
    api.onCall = (call, count) {
      if (call == 'save' && count == 3) cancellation.cancel();
    };

    expect(
      failure(await split(cancellation: cancellation)),
      isA<PdfCancelled>(),
    );
    expect(progress.last, 'gravando');
    expect(files(), isEmpty);
  });

  test('cancelado, uma falha do nativo ainda responde cancelado', () async {
    final cancellation = PdfCancellation();
    api.onCall = (call, _) {
      if (call != 'save') return;
      cancellation.cancel();
      throw PlatformException(code: 'failed');
    };

    expect(
      failure(await merge(cancellation: cancellation)),
      isA<PdfCancelled>(),
    );
    expect(files(), isEmpty);
  });
}
