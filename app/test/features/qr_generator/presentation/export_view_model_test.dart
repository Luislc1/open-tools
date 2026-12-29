import 'dart:async';

import 'package:app/features/qr_generator/domain/file_sharer.dart';
import 'package:app/features/qr_generator/domain/qr_exporter.dart';
import 'package:app/features/qr_generator/domain/qr_readability_checker.dart';
import 'package:app/features/qr_generator/domain/qr_style.dart';
import 'package:app/features/qr_generator/presentation/export/export_view_model.dart';
import 'package:app/features/qr_generator/presentation/form/qr_form_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';
import 'history_support.dart';

void main() {
  late FakeQrExporter exporter;
  late FakeQrReadabilityChecker checker;
  late FakeQrAppearanceCheck appearance;
  late FakeFileSharer sharer;
  late List<String> discarded;
  late int exported;
  late bool saved;

  setUp(() {
    exporter = FakeQrExporter();
    checker = FakeQrReadabilityChecker();
    appearance = FakeQrAppearanceCheck();
    sharer = FakeFileSharer();
    discarded = [];
    exported = 0;
    saved = true;
  });

  ExportViewModel build() => ExportViewModel(
    data: QrFormResult(wifi(), fakeMatrix(), const QrStyle()),
    exporter: exporter,
    checker: checker,
    appearance: appearance,
    sharer: sharer,
    discard: (file) async => discarded.add(file.path),
    onExported: () async {
      exported++;
      return saved;
    },
  );

  testWidgets('confere o arquivo final, compartilha, apaga e mostra Pronto', (
    tester,
  ) async {
    final model = build();
    await model.export();
    expect(checker.expectedTexts.single, wifi().payload);
    expect(sharer.shared.single.path, '/temporario/qr.png');
    expect(discarded, ['/temporario/qr.png']);
    expect(model.state, isA<ExportDone>());
    expect(exported, 1);
    await tester.pump(const Duration(milliseconds: 1499));
    expect(model.state, isA<ExportDone>());
    await tester.pump(const Duration(milliseconds: 1));
    expect(model.state, isA<ExportIdle>());
    model.dispose();
  });

  testWidgets('o andamento só aparece depois de 300 ms; toque duplo ignorado', (
    tester,
  ) async {
    exporter.gate = Completer();
    final model = build();
    unawaited(model.export());
    unawaited(model.export());
    expect((model.state as ExportPreparing).slow, isFalse);
    await tester.pump(const Duration(milliseconds: 299));
    expect((model.state as ExportPreparing).slow, isFalse);
    await tester.pump(const Duration(milliseconds: 1));
    expect((model.state as ExportPreparing).slow, isTrue);
    // As escolhas ficam presas enquanto prepara.
    model.selectWidth(512);
    expect(model.width, 1024);
    exporter.gate!.complete();
    await tester.pump();
    expect(exporter.requests, hasLength(1));
    model.dispose();
  });

  test('o arquivo só é apagado depois que a folha fecha', () async {
    sharer.gate = Completer();
    final model = build();
    final run = model.export();
    await pumpEventQueue();
    expect(model.state, isA<ExportSharing>());
    expect(discarded, isEmpty);
    sharer.gate!.complete();
    await run;
    expect(discarded, hasLength(1));
  });

  test('cancelar não é erro e não vai para o histórico', () async {
    sharer.outcome = ShareOutcome.cancelled;
    final model = build();
    await model.export();
    expect(model.state, isA<ExportIdle>());
    expect(exported, 0);
    expect(discarded, hasLength(1));
  });

  test('ilegível só segue com escolha explícita', () async {
    checker.readable = false;
    final model = build();
    await model.export();
    expect(model.state, isA<ExportUnreadable>());
    expect(sharer.shared, isEmpty);
    await model.export();
    expect(sharer.shared, isEmpty);
    await model.exportAnyway();
    expect(sharer.shared, hasLength(1));
    expect(discarded, hasLength(1));
    model.dispose();
  });

  test('mudar a escolha ou sair descarta o arquivo ilegível', () async {
    checker.readable = false;
    final model = build();
    await model.export();
    model.selectWidth(512);
    expect(model.state, isA<ExportIdle>());
    expect(discarded, hasLength(1));
    await model.export();
    model.dispose();
    expect(discarded, hasLength(2));
  });

  test('sem conferência, avisa e permite', () async {
    checker.failure = const ReadabilityUnavailable();
    final model = build();
    await model.export();
    expect(model.readingUnavailable, isTrue);
    expect(sharer.shared, hasLength(1));
    model.dispose();
  });

  test('SVG é conferido pela aparência', () async {
    appearance.readable = false;
    final model = build()..selectFormat(QrExportFormat.svg);
    await model.export();
    expect(appearance.requests.single.expectedText, wifi().payload);
    expect(checker.expectedTexts, isEmpty);
    expect(model.state, isA<ExportUnreadable>());
    model.dispose();
  });

  test('voltar durante a preparação cancela e apaga', () async {
    exporter.gate = Completer();
    final model = build();
    final run = model.export();
    model.dispose();
    exporter.gate!.complete();
    await run;
    expect(checker.expectedTexts, isEmpty, reason: 'nem chega a conferir');
    expect(sharer.shared, isEmpty);
    expect(discarded, hasLength(1));
    expect(exported, 0);
  });

  test('voltar durante a conferência cancela e apaga', () async {
    checker.gate = Completer();
    final model = build();
    final run = model.export();
    await pumpEventQueue();
    model.dispose();
    checker.gate!.complete();
    await run;
    expect(sharer.shared, isEmpty);
    expect(discarded, hasLength(1));
  });

  test('cada falha, e tentar de novo', () async {
    for (final (failure, shown) in [
      (const ExportOutOfSpace(), ExportFailure.outOfSpace),
      (const ExportInvalidLogo(), ExportFailure.invalidLogo),
      (const ExportWriteFailed(), ExportFailure.write),
    ]) {
      exporter.failure = failure;
      final model = build();
      await model.export();
      expect((model.state as ExportFailed).failure, shown);
      exporter.failure = null;
      await model.export();
      expect(model.state, isA<ExportDone>());
      model.dispose();
    }
    sharer.failure = const SharingUnavailable();
    final model = build();
    await model.export();
    expect((model.state as ExportFailed).failure, ExportFailure.share);
    expect(discarded.length, 4);
  });

  test('falha no histórico não desfaz a exportação', () async {
    saved = false;
    final model = build();
    await model.export();
    expect(model.state, isA<ExportDone>());
    expect(model.historyFailed, isTrue);
    model.dispose();
  });
}
