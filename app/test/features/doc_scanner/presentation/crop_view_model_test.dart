import 'dart:async';

import 'package:app/features/doc_scanner/domain/page_processor.dart';
import 'package:app/features/doc_scanner/presentation/crop/crop_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late PathPageProcessor processor;
  late FakeDecoder decoder;
  final page = ScanPage(
    id: 1,
    path: photoPath(1),
    corners: inset(0.2),
    automaticCorners: inset(0.1),
    quarterTurns: 1,
    filter: ScanFilter.enhance,
  );

  setUp(() {
    processor = PathPageProcessor();
    decoder = FakeDecoder();
  });

  CropViewModel create() =>
      CropViewModel(processor: processor, page: page, decode: decoder.call);

  test('pede a foto inteira, sem giro nem filtro', () async {
    final viewModel = create();
    await viewModel.load();

    final asked = processor.previewed.single;
    expect(asked.corners, ScanCorners.full);
    expect(asked.quarterTurns, 0);
    expect(asked.filter, ScanFilter.original);
    expect(viewModel.photo, isA<CropReady>());
    expect(viewModel.result, page);
    viewModel.dispose();
    expect(decoder.made.single.debugDisposed, isTrue);
  });

  test('a falha aparece e dá para tentar de novo', () async {
    processor.failures[page.path] = const ScanOutOfMemory();
    final viewModel = create();
    await viewModel.load();
    expect(
      viewModel.photo,
      isA<CropFailed>().having(
        (photo) => photo.failure,
        'falha',
        isA<ScanOutOfMemory>(),
      ),
    );
    expect(viewModel.result, isNull);

    processor.failures.clear();
    await viewModel.load();
    expect(viewModel.photo, isA<CropReady>());
    viewModel.dispose();
  });

  test('bytes que não são imagem são falha', () async {
    decoder.broken = true;
    final viewModel = create();
    await viewModel.load();
    expect(viewModel.photo, isA<CropFailed>());
    viewModel.dispose();
  });

  test('sair cancela a prévia e não avisa depois', () async {
    processor.gate = Completer<void>();
    final viewModel = create();
    var changes = 0;
    viewModel.addListener(() => changes++);
    final loading = viewModel.load();
    unawaited(viewModel.load());
    expect(processor.previewed, hasLength(1));
    expect(processor.previewCancellations.single.isCancelled, isFalse);
    viewModel.dispose();
    expect(processor.previewCancellations.single.isCancelled, isTrue);
    processor.gate!.complete();
    await loading;
    expect(changes, 1);
    expect(decoder.made, isEmpty);
  });

  test('o canto não sai da foto e o recorte inválido não é entregue', () async {
    final viewModel = create();
    await viewModel.load();

    viewModel.moveCorner(ScanCorner.topLeft, const ScanPoint(-1, 2));
    expect(viewModel[ScanCorner.topLeft], const ScanPoint(0, 1));
    expect(viewModel.problem, isNotNull);
    expect(viewModel.result, isNull);

    viewModel.moveCorner(ScanCorner.topLeft, const ScanPoint(0.9, 0.9));
    expect(viewModel.problem, CornerProblem.notConvex);
    viewModel.moveCorner(ScanCorner.topLeft, viewModel[ScanCorner.topRight]);
    expect(viewModel.problem, CornerProblem.tooSmall);
    viewModel.dispose();
  });

  test('volta ao recorte automático', () async {
    final viewModel = create();
    await viewModel.load();
    expect(viewModel.canReset, isTrue);
    viewModel.reset();
    expect(viewModel.canReset, isFalse);
    expect(viewModel.result!.corners, page.automaticCorners);
    expect(viewModel.result!.quarterTurns, 1);
    expect(viewModel.result!.filter, ScanFilter.enhance);
    viewModel.dispose();
  });

  test('os passos de ida e volta não deixam resto', () {
    final viewModel = create()..reset();
    const corner = ScanCorner.topLeft;
    for (final dx in [CropViewModel.step, -CropViewModel.step]) {
      for (var i = 0; i < 7; i++) {
        viewModel.moveCorner(corner, viewModel.nudged(corner, dx, 0));
      }
    }
    expect(viewModel.canReset, isFalse);
    viewModel.dispose();
  });
}
