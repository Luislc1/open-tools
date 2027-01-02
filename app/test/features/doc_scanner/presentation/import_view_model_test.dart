import 'dart:async';

import 'package:app/core/photos/photo_picker.dart';
import 'package:app/features/doc_scanner/presentation/import/import_result.dart';
import 'package:app/features/doc_scanner/presentation/import/import_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  late FakePhotoPicker picker;
  late PathPageProcessor processor;

  setUp(() {
    picker = FakePhotoPicker();
    processor = PathPageProcessor();
  });

  ImportViewModel create({int pageCount = 0}) => ImportViewModel(
    picker: picker,
    processor: processor,
    pageCount: pageCount,
  );

  Future<ImportResult?> run(ImportViewModel viewModel) async {
    await viewModel.run(PhotoSource.gallery);
    return viewModel.takeResult();
  }

  test(
    'com folha entra em Cores vivas; sem folha, inteira e Original',
    () async {
      processor.found[photoPath(1)] = inset(0.1);
      final viewModel = create();
      final result = (await run(viewModel))!;
      viewModel.dispose();

      expect(result.photos.map((photo) => photo.input.path), [
        photoPath(1),
        photoPath(2),
      ]);
      expect(result.photos[0].input.corners, inset(0.1));
      expect(result.photos[0].filter, ScanFilter.vivid);
      expect(result.photos[1].input.corners, ScanCorners.full);
      expect(result.photos[1].sheetFound, isFalse);
      expect(result.photos[1].filter, ScanFilter.original);
      expect(picker.discarded, isEmpty);
    },
  );

  test('recusa com o número da foto e descarta só a cópia dela', () async {
    picker.picked = copies(4);
    processor.failures[photoPath(1)] = const ScanImageRejected(
      ScanImageProblem.tooLarge,
    );
    processor.detectFailures[photoPath(3)] = const ScanOutOfMemory();
    // A procura falhou, mas a foto abre.
    processor.detectFailures[photoPath(4)] = const ScanOperationFailed();
    final viewModel = create();
    final result = (await run(viewModel))!;

    expect(result.refusals.map((refusal) => refusal.photoNumber), [1, 3]);
    expect(result.refusals[1].failure, isA<ScanOutOfMemory>());
    expect(result.photos.map((photo) => photo.input.path), [
      photoPath(2),
      photoPath(4),
    ]);
    expect(picker.discarded, {photoPath(1), photoPath(3)});
    viewModel.dispose();
  });

  test('desistir não é erro', () async {
    for (final giveUp in [
      () => picker.picked = const [],
      () => picker.failure = const PickCancelled(),
    ]) {
      giveUp();
      final viewModel = create();
      expect(await run(viewModel), isNull);
      expect(viewModel.state, isA<ImportDone>());
      viewModel.dispose();
    }
  });

  test('a falha do seletor fica na tela', () async {
    picker.failure = const PickOutOfSpace();
    final viewModel = create();
    await viewModel.run(PhotoSource.files);
    expect(
      viewModel.state,
      isA<ImportFailed>().having(
        (state) => state.failure,
        'falha',
        isA<PickOutOfSpace>(),
      ),
    );
    viewModel.dispose();
  });

  test('o que não cabe nas 100 páginas não entra', () async {
    final viewModel = create(pageCount: 99);
    final result = (await run(viewModel))!;
    expect(result.photos, isEmpty);
    expect(result.remainingAtLimit, 1);
    expect(picker.discarded, {photoPath(1), photoPath(2)});
    viewModel.dispose();

    final fits = create(pageCount: 98);
    expect((await run(fits))!.photos, hasLength(2));
    fits.dispose();

    final full = create(pageCount: ScanSession.maxPages);
    picker.sources.clear();
    expect((await run(full))!.remainingAtLimit, 0);
    expect(picker.sources, isEmpty);
    full.dispose();
  });

  test('sem páginas e sem fotos aceitas, fica na própria tela', () async {
    processor.failures[photoPath(1)] = const ScanImageRejected(
      ScanImageProblem.unreadable,
    );
    processor.failures[photoPath(2)] = const ScanImageRejected(
      ScanImageProblem.unsupportedFormat,
    );
    final viewModel = create();
    await viewModel.run(PhotoSource.gallery);
    expect(viewModel.state, isA<ImportNothing>());
    viewModel.takePhotoInstead();
    final result = viewModel.takeResult()!;
    expect(result.takePhoto, isTrue);
    expect(result.refusals, hasLength(2));
    viewModel.dispose();

    final withPages = create(pageCount: 3);
    expect((await run(withPages))!.refusals, hasLength(2));
    withPages.dispose();
  });

  test('sair durante a leitura descarta todas as cópias', () async {
    processor.gate = Completer<void>();
    final viewModel = create();
    final running = viewModel.run(PhotoSource.gallery);
    await pumpEventQueue();
    expect(viewModel.state, isA<ImportReading>());
    viewModel.dispose();
    processor.gate!.complete();
    await running;
    expect(picker.discarded, {photoPath(1), photoPath(2)});
  });

  test('o seletor que responde depois da saída não deixa cópias', () async {
    picker.gate = Completer<void>();
    final viewModel = create();
    final running = viewModel.run(PhotoSource.gallery);
    viewModel.dispose();
    expect(picker.cancellation!.isCancelled, isTrue);
    picker.gate!.complete();
    await running;
    expect(picker.discarded, {photoPath(1), photoPath(2)});
  });

  test('o resultado que ninguém buscou é descartado', () async {
    final viewModel = create();
    await viewModel.run(PhotoSource.gallery);
    viewModel.dispose();
    expect(picker.discarded, {photoPath(1), photoPath(2)});
  });

  test('o andamento da cópia chega ao estado, sem disparo duplo', () async {
    picker.gate = Completer<void>();
    final viewModel = create();
    final running = viewModel.run(PhotoSource.gallery);
    unawaited(viewModel.run(PhotoSource.gallery));
    picker.progress!(1, 4);
    expect(
      viewModel.state,
      isA<ImportPicking>().having((state) => state.copied, 'copiado', 0.25),
    );
    expect(picker.sources, hasLength(1));
    picker.gate!.complete();
    await running;
    viewModel.dispose();
  });
}
