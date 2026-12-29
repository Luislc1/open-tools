import 'dart:async';

import 'package:app/core/sharing/file_sharer.dart';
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
  late FakeExportedFiles files;
  late int exported;
  late bool saved;

  setUp(() {
    exporter = FakeQrExporter();
    checker = FakeQrReadabilityChecker();
    appearance = FakeQrAppearanceCheck();
    sharer = FakeFileSharer();
    files = FakeExportedFiles();
    exported = 0;
    saved = true;
  });

  ExportViewModel build() => ExportViewModel(
    data: QrFormResult(wifi(), fakeMatrix(), const QrStyle()),
    exporter: exporter,
    checker: checker,
    appearance: appearance,
    sharer: sharer,
    files: files,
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
    // Entregue a outro app: fica para depois.
    expect(files.later, ['/temporario/qr.png']);
    expect(files.discarded, isEmpty);
    expect(model.state, isA<ExportDone>());
    expect(exported, 1);
    await tester.pump(const Duration(milliseconds: 1499));
    expect(model.state, isA<ExportDone>());
    await tester.pump(const Duration(milliseconds: 1));
    expect(model.state, isA<ExportIdle>());
    model.dispose();
  });

  for (final (format, mimeType) in [
    (QrExportFormat.png, 'image/png'),
    (QrExportFormat.svg, 'image/svg+xml'),
  ]) {
    testWidgets('entrega o ${format.name} como $mimeType, sem outro nome', (
      tester,
    ) async {
      final model = build()..selectFormat(format);

      await model.export();

      expect(sharer.shared.single.mimeType, mimeType);
      expect(sharer.shared.single.name, isNull);
      model.dispose();
    });
  }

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
    expect(files.discarded, isEmpty);
    expect(files.later, isEmpty);
    sharer.gate!.complete();
    await run;
    expect(files.later, hasLength(1));
  });

  test('cancelar não é erro e não vai para o histórico', () async {
    sharer.outcome = ShareOutcome.cancelled;
    final model = build();
    await model.export();
    expect(model.state, isA<ExportIdle>());
    expect(exported, 0);
    expect(files.discarded, hasLength(1));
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
    expect(files.later, hasLength(1));
    model.dispose();
  });

  test('mudar a escolha ou sair descarta o arquivo ilegível', () async {
    checker.readable = false;
    final model = build();
    await model.export();
    model.selectWidth(512);
    expect(model.state, isA<ExportIdle>());
    expect(files.discarded, hasLength(1));
    await model.export();
    model.dispose();
    expect(files.discarded, hasLength(2));
  });

  test('sem conferência, avisa e permite', () async {
    checker.failure = const ReadabilityUnavailable();
    final model = build();
    await model.export();
    expect(model.readingUnavailable, isTrue);
    expect(sharer.shared, hasLength(1));
    model.dispose();
  });

  test(
    'SVG é conferido por um PNG da mesma matriz e do mesmo estilo',
    () async {
      appearance.readable = false;
      final model = build()..selectFormat(QrExportFormat.svg);
      await model.export();
      final checked = appearance.requests.single;
      final written = exporter.requests.single;
      expect(written.format, QrExportFormat.svg);
      expect(checked.matrix, same(written.matrix));
      expect(checked.style, same(written.style));
      expect(checked.expectedText, wifi().payload);
      expect(checker.expectedTexts, isEmpty);
      expect(model.state, isA<ExportUnreadable>());
      model.dispose();
    },
  );

  test(
    'o compartilhamento que lança apaga o arquivo e mostra o erro',
    () async {
      sharer.thrown = StateError('quebrou');
      final model = build();
      await expectLater(model.export(), throwsStateError);
      expect((model.state as ExportFailed).failure, ExportFailure.share);
      expect(files.discarded, ['/temporario/qr.png']);
      expect(files.later, isEmpty);
      expect(exported, 0);

      sharer.thrown = null;
      await model.export();
      expect(model.state, isA<ExportDone>());
      model.dispose();
    },
  );

  test('voltar durante a preparação cancela e apaga', () async {
    exporter.gate = Completer();
    final model = build();
    final run = model.export();
    model.dispose();
    exporter.gate!.complete();
    await run;
    expect(checker.expectedTexts, isEmpty, reason: 'nem chega a conferir');
    expect(sharer.shared, isEmpty);
    expect(files.discarded, hasLength(1));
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
    expect(files.discarded, hasLength(1));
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
    // Os três que deram certo ficam para depois; o que falhou sai já.
    expect(files.later, hasLength(3));
    expect(files.discarded, hasLength(1));
    model.dispose();
  });

  test('o exportador que lança mostra a falha e não prende a tela', () async {
    exporter.thrown = StateError('quebrou');
    final model = build();

    await expectLater(model.export(), throwsStateError);

    expect((model.state as ExportFailed).failure, ExportFailure.write);
    model.dispose();
  });

  test('a conferência que lança depois de fechar também apaga', () async {
    checker
      ..gate = Completer<void>()
      ..thrown = StateError('quebrou');
    final model = build();
    final exporting = model.export();
    await pumpEventQueue();
    model.dispose();
    checker.gate!.complete();

    await expectLater(exporting, throwsStateError);
    expect(files.discarded, hasLength(1));
  });

  test('a conferência que lança apaga o arquivo e não prende a tela', () async {
    checker.thrown = StateError('quebrou');
    final model = build();
    await expectLater(model.export(), throwsStateError);
    expect((model.state as ExportFailed).failure, ExportFailure.write);
    expect(files.discarded, ['/temporario/qr.png']);
    expect(sharer.shared, isEmpty);
    model.dispose();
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
