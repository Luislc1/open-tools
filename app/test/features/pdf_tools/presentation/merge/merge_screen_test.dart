import 'dart:async';

import 'package:app/core/result.dart';
import 'package:app/core/sharing/file_sharer.dart';
import 'package:app/features/pdf_tools/domain/pdf_writer.dart';
import 'package:app/features/pdf_tools/presentation/merge/merge_messages.dart';
import 'package:app/shared/theme/tokens.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../support/contrast.dart';
import '../../../../support/pump_app.dart';
import '../../support/fakes.dart';
import 'merge_support.dart';

void main() {
  setUpAll(loadAppFont);

  late MergeFakes fakes;
  setUp(() => fakes = MergeFakes());

  Future<void> tap(
    WidgetTester tester,
    String text, {
    bool settle = true,
  }) async {
    final finder = find.text(text);
    // Com fonte grande, a ação está no fim da rolagem.
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        200,
        scrollable: find.byType(Scrollable).first,
      );
    }
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    if (settle) await tester.pumpAndSettle();
  }

  Future<void> chooseTwo(WidgetTester tester) async {
    await pumpMerge(tester, fakes);
    await tap(tester, 'Escolher PDFs');
  }

  double top(WidgetTester tester, String text) =>
      tester.getTopLeft(find.text(text)).dy;

  /// O que o VoiceOver ouviu.
  List<String> listenAnnouncements(WidgetTester tester) {
    final heard = <String>[];
    tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(
      SystemChannels.accessibility,
      (message) async {
        final map = message! as Map<Object?, Object?>;
        if (map['type'] == 'announce') {
          heard.add((map['data']! as Map)['message'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<Object?>(
            SystemChannels.accessibility,
            null,
          ),
    );
    return heard;
  }

  testWidgets('escolhe, une e compartilha', (tester) async {
    useScreen(tester);
    final heard = listenAnnouncements(tester);
    await pumpMerge(tester, fakes);
    expect(find.text('Escolha dois ou mais PDFs'), findsOneWidget);

    await tap(tester, 'Escolher PDFs');
    expect(find.text('2 arquivos'), findsOneWidget);
    expect(find.text('5 páginas · 0,1\u00a0MB'), findsNWidgets(2));
    expect(find.text('Antes de unir'), findsNothing);

    await tap(tester, 'Unir 2 PDFs');
    expect(find.text('PDF pronto'), findsOneWidget);
    expect(find.text('10 páginas · 0,1\u00a0MB'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'contrato-padaria-unido',
    );
    expect(heard, contains('PDF pronto'));

    await tester.tap(find.text('Salvar ou compartilhar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Pronto'), findsOneWidget);
    expect(fakes.sharer.shared.single.name, 'contrato-padaria-unido.pdf');
    await tester.pump(AppMotion.doneHold);
    expect(find.text('Salvar ou compartilhar'), findsOneWidget);
  });

  Future<void> share(WidgetTester tester) async {
    await tester.tap(find.text('Salvar ou compartilhar'));
    await tester.pump();
    await tester.pump(AppMotion.doneHold);
    await tester.pumpAndSettle();
  }

  testWidgets('reenviar no fim do prazo renova antes de abrir a folha', (
    tester,
  ) async {
    useScreen(tester);
    await chooseTwo(tester);
    await tap(tester, 'Unir 2 PDFs');
    await share(tester);

    fakes.clock = fakes.clock.add(const Duration(minutes: 9, seconds: 59));
    fakes.sharer.gate = Completer<void>();
    await tester.tap(find.text('Salvar ou compartilhar'));
    await tester.pump();

    expect(fakes.files.later, hasLength(2), reason: 'renovado com ela aberta');
    expect(fakes.writer.merged, hasLength(1));
    fakes.sharer.gate!.complete();
    await tester.pump();
    await tester.pump(AppMotion.doneHold);
  });

  testWidgets('depois do prazo, gera de novo e mantém o nome', (tester) async {
    useScreen(tester);
    await chooseTwo(tester);
    await tap(tester, 'Unir 2 PDFs');
    await share(tester);
    await tester.enterText(find.byType(TextField), 'ata-final');
    await tester.pump();

    fakes.clock = fakes.clock.add(const Duration(minutes: 10));
    await share(tester);

    expect(fakes.writer.merged, hasLength(2));
    expect(fakes.sharer.shared, hasLength(2));
    expect(fakes.sharer.shared.last.name, 'ata-final.pdf');
  });

  testWidgets('nome vazio mostra o erro e desliga a ação', (tester) async {
    useScreen(tester);
    await chooseTwo(tester);
    await tap(tester, 'Unir 2 PDFs');
    await tester.enterText(find.byType(TextField), '');
    await tester.pump();

    expect(find.text('Escreva um nome para o arquivo.'), findsOneWidget);
    expect(
      tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
      isNull,
    );
  });

  testWidgets('voltar do "Pronto" volta à lista', (tester) async {
    useScreen(tester);
    await chooseTwo(tester);
    await tap(tester, 'Unir 2 PDFs');

    await tester.tap(find.bySemanticsLabel('Voltar'));
    await tester.pumpAndSettle();

    expect(find.text('2 arquivos'), findsOneWidget);
    expect(fakes.files.discarded, hasLength(1));
  });

  testWidgets('com um arquivo, a ação fica desligada', (tester) async {
    useScreen(tester);
    fakes.picker.picked = [fakeFile('contrato-padaria.pdf')];
    await chooseTwo(tester);

    expect(find.text('Escolha pelo menos dois PDFs.'), findsOneWidget);
    expect(
      tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
      isNull,
    );
  });

  testWidgets('recusados aparecem com o motivo, e os outros ficam', (
    tester,
  ) async {
    useScreen(tester);
    final heard = listenAnnouncements(tester);
    fakes.picker.picked = [
      fakeFile('contrato-padaria.pdf'),
      fakeFile('orcamento.pdf'),
      fakeFile('manual-forno.pdf'),
    ];
    fakes.reader.failures['orcamento.pdf'] = const PdfPasswordProtected();
    fakes.reader.failures['manual-forno.pdf'] = const PdfRestricted();
    await chooseTwo(tester);

    expect(
      find.text('2 arquivos não entraram. Os outros continuam na lista.'),
      findsOneWidget,
    );
    expect(
      find.text(
        '${isolated('orcamento.pdf')} tem senha. '
        'O Open Tool não abre arquivos com senha.',
      ),
      findsOneWidget,
    );
    expect(find.text('contrato-padaria.pdf'), findsOneWidget);
    // Um anúncio só, com todos os motivos e sem a contagem.
    expect(heard, hasLength(1));
    expect(heard.last, contains('2 arquivos não entraram.'));
    expect(heard.last, contains('tem senha'));
    expect(heard.last, contains('não permite alterações'));

    await tap(tester, 'Entendi');
    expect(find.textContaining('não entraram'), findsNothing);
  });

  testWidgets('uma recusa só também é o último anúncio', (tester) async {
    useScreen(tester);
    final heard = listenAnnouncements(tester);
    fakes.reader.failures['cardapio-verao.pdf'] = const PdfPasswordProtected();
    await chooseTwo(tester);

    expect(heard.last, contains('tem senha'));
    expect(heard, isNot(contains('1 arquivo')));
  });

  testWidgets('PDF assinado leva a etiqueta', (tester) async {
    useScreen(tester, size: const Size(390, 1400));
    fakes.reader.features = {PdfFeature.signature};
    await chooseTwo(tester);

    expect(find.text('Assinado'), findsNWidgets(2));
  });

  testWidgets('um nome com inversão de direção fica isolado', (tester) async {
    useScreen(tester);
    final heard = listenAnnouncements(tester);
    fakes.picker.picked = [fakeFile('ata\u2069\u202Efdp.pdf')];
    await chooseTwo(tester);
    await tester.tap(
      find.bySemanticsLabel('Tirar \u2068ata\u202Efdp.pdf\u2069 da lista'),
    );
    await tester.pumpAndSettle();

    expect(heard, contains('\u2068ata\u202Efdp.pdf\u2069 saiu da lista'));
  });

  testWidgets('antes dos 300 ms, a tela não muda', (tester) async {
    useScreen(tester);
    final heard = listenAnnouncements(tester);
    await chooseTwo(tester);
    fakes.writer.gate = Completer<void>();
    await tester.tap(find.text('Unir 2 PDFs'));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Adicionar PDF'), findsOneWidget);
    expect(
      find.text('O PDF sai na ordem da lista. Os originais não mudam.'),
      findsOneWidget,
    );
    final remove = find.bySemanticsLabel(
      'Tirar ${isolated('cardapio-verao.pdf')} da lista',
    );
    expect(remove, findsOneWidget);
    await tester.tap(remove);
    await tester.pump();
    expect(find.text('2 arquivos'), findsOneWidget);
    expect(heard.where((message) => message.contains('saiu')), isEmpty);
    fakes.writer.gate!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('com fonte grande, Cancelar fica fixo', (tester) async {
    useScreen(tester, size: const Size(320, 568), textScale: 2);
    await chooseTwo(tester);
    fakes.writer.gate = Completer<void>();
    await tap(tester, 'Unir 2 PDFs', settle: false);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.text('Cancelar').hitTestable(), findsOneWidget);
    expect(
      find.ancestor(
        of: find.text('Cancelar'),
        matching: find.byType(CustomScrollView),
      ),
      findsNothing,
    );
    fakes.writer.gate!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('a falha de compartilhamento aparece e é dita', (tester) async {
    useScreen(tester);
    final heard = listenAnnouncements(tester);
    fakes.sharer.result = const Err(SharingUnavailable());
    await chooseTwo(tester);
    await tap(tester, 'Unir 2 PDFs');
    await tap(tester, 'Salvar ou compartilhar');

    const message = 'Não deu para abrir o compartilhamento. Tente de novo.';
    expect(find.text(message), findsOneWidget);
    expect(heard, contains(message));
  });

  testWidgets('falhou ao refazer o PDF vencido: o nome fica', (tester) async {
    useScreen(tester);
    await chooseTwo(tester);
    await tap(tester, 'Unir 2 PDFs');
    await tester.enterText(find.byType(TextField), 'ata-final');
    await tester.pump();
    await share(tester);

    fakes.clock = fakes.clock.add(const Duration(minutes: 10));
    fakes.writer.failure = const PdfOperationFailed();
    await tap(tester, 'Salvar ou compartilhar');
    fakes.writer.failure = null;
    await tap(tester, 'Tentar de novo');

    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'ata-final',
    );
  });

  testWidgets('avisa só o que aquele conjunto perde', (tester) async {
    useScreen(tester, size: const Size(390, 1400));
    fakes.reader.features = {PdfFeature.bookmarks, PdfFeature.form};
    await chooseTwo(tester);

    expect(find.text('Antes de unir'), findsOneWidget);
    expect(
      find.textContaining('Os de ${isolated('cardapio-verao.pdf')}'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Os de ${isolated('contrato-padaria.pdf')}'),
      findsNothing,
    );
    expect(find.textContaining('Formulário: o que foi'), findsNWidgets(2));
    expect(find.textContaining('Assinatura'), findsNothing);
    expect(find.text('Formulário'), findsNWidgets(2));
  });

  testWidgets('reordena pelo botão da alça, sem arrastar', (tester) async {
    useScreen(tester);
    final heard = listenAnnouncements(tester);
    await chooseTwo(tester);

    await tester.tap(
      find.bySemanticsLabel(
        'Mover ${isolated('cardapio-verao.pdf')}. Arraste para mudar a ordem',
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mover para cima'));
    await tester.pumpAndSettle();

    expect(
      top(tester, 'cardapio-verao.pdf'),
      lessThan(top(tester, 'contrato-padaria.pdf')),
    );
    expect(
      heard,
      contains('${isolated('cardapio-verao.pdf')}, posição 1 de 2'),
    );
  });

  testWidgets('a linha tem as ações de mover para o VoiceOver', (tester) async {
    useScreen(tester);
    final semantics = tester.ensureSemantics();
    await chooseTwo(tester);

    final row = find.bySemanticsLabel(
      RegExp('^${isolated('contrato-padaria.pdf')}, 5'),
    );
    final id = tester.getSemantics(row).id;
    final data = tester.getSemantics(row).getSemanticsData();
    expect(data.label, endsWith('posição 1 de 2'));
    final actions = [
      for (final id in data.customSemanticsActionIds!)
        CustomSemanticsAction.getAction(id)!.label,
    ];
    expect(actions, ['Mover para baixo']);

    tester.semantics.customAction(
      find.semantics.byLabel(data.label),
      const CustomSemanticsAction(label: 'Mover para baixo'),
    );
    await tester.pumpAndSettle();
    expect(
      top(tester, 'cardapio-verao.pdf'),
      lessThan(top(tester, 'contrato-padaria.pdf')),
    );
    // O mesmo nó: o foco do VoiceOver acompanha a linha.
    expect(tester.getSemantics(row).id, id);
    semantics.dispose();
  });

  testWidgets('reordena arrastando pela alça', (tester) async {
    useScreen(tester);
    await chooseTwo(tester);

    final gesture = await tester.startGesture(
      tester.getCenter(
        find.bySemanticsLabel(
          'Mover ${isolated('contrato-padaria.pdf')}. '
          'Arraste para mudar a ordem',
        ),
      ),
    );
    for (var step = 0; step < 5; step++) {
      await gesture.moveBy(const Offset(0, 30));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await gesture.up();
    await tester.pumpAndSettle();

    expect(
      top(tester, 'cardapio-verao.pdf'),
      lessThan(top(tester, 'contrato-padaria.pdf')),
    );
  });

  testWidgets('tirar o último volta ao vazio', (tester) async {
    useScreen(tester);
    final heard = listenAnnouncements(tester);
    await chooseTwo(tester);
    for (final name in ['contrato-padaria.pdf', 'cardapio-verao.pdf']) {
      await tester.tap(
        find.bySemanticsLabel('Tirar ${isolated(name)} da lista'),
      );
      await tester.pumpAndSettle();
    }

    expect(find.text('Escolha dois ou mais PDFs'), findsOneWidget);
    expect(heard, contains('${isolated('cardapio-verao.pdf')} saiu da lista'));
    expect(fakes.picker.discarded, hasLength(2));
  });

  testWidgets('andamento só depois de 300 ms, com cancelar', (tester) async {
    useScreen(tester);
    final heard = listenAnnouncements(tester);
    await chooseTwo(tester);
    fakes.writer.gate = Completer<void>();

    await tester.tap(find.text('Unir 2 PDFs'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Cancelar'), findsNothing);
    await tester.tap(find.text('Unir 2 PDFs'));
    await tester.pump(const Duration(milliseconds: 150));

    expect(find.text('Unindo os arquivos: 0 de 1'), findsOneWidget);
    expect(find.text('0%'), findsOneWidget);
    expect(find.text('Adicionar PDF'), findsNothing);
    expect(heard, contains('Unindo os arquivos: 0 de 1'));
    expect(fakes.writer.merged, hasLength(1));

    await tester.tap(find.text('Cancelar'));
    await tester.pump();
    expect(find.text('Cancelando.'), findsOneWidget);
    fakes.writer.gate!.complete();
    await tester.pumpAndSettle();

    expect(find.text('Unir 2 PDFs'), findsOneWidget);
    expect(heard, contains('Cancelado. Nada foi salvo.'));
  });

  testWidgets('a gravação final é dita como tal', (tester) async {
    useScreen(tester);
    await chooseTwo(tester);
    fakes.writer.savingGate = Completer<void>();
    await tester.tap(find.text('Unir 2 PDFs'));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Gravando o arquivo'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pump();
    expect(
      find.text(
        'Cancelando. O arquivo é descartado assim que a gravação terminar.',
      ),
      findsOneWidget,
    );
    fakes.writer.savingGate!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('a cópia demorada mostra andamento e cancela', (tester) async {
    useScreen(tester);
    final heard = listenAnnouncements(tester);
    final picker = _CopyingPicker();
    fakes.picker = picker;
    await pumpMerge(tester, fakes);
    await tester.tap(find.text('Escolher PDFs'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Cancelar'), findsNothing);
    await tester.pump(const Duration(milliseconds: 150));

    expect(find.text('Copiando os arquivos'), findsOneWidget);
    expect(find.text('25%'), findsOneWidget);
    expect(heard, contains('Copiando os arquivos'));

    await tester.tap(find.text('Cancelar'));
    picker.gate!.complete();
    await tester.pumpAndSettle();

    expect(find.text('Escolha dois ou mais PDFs'), findsOneWidget);
    expect(find.text('Cancelar'), findsNothing);
  });

  testWidgets('a leitura demorada é mostrada, e dá para tirar', (tester) async {
    useScreen(tester);
    fakes.reader.gate = Completer<void>();
    await pumpMerge(tester, fakes);
    await tester.tap(find.text('Escolher PDFs'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Lendo os arquivos'), findsOneWidget);
    expect(find.text('Lendo o arquivo'), findsNWidgets(2));
    fakes.reader.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Unir 2 PDFs'), findsOneWidget);
  });

  for (final (failure, message) in [
    (
      const PdfOutOfSpace(),
      'Não deu para criar o PDF porque falta espaço no aparelho. Libere uns '
          '30 MB e tente de novo.',
    ),
    (
      const PdfOutOfMemory(),
      'Não deu para terminar porque o aparelho ficou sem memória. Feche '
          'outros apps ou use menos páginas e tente de novo.',
    ),
    (
      const PdfOperationFailed(),
      'Não deu para concluir. Os originais não mudaram. Tente de novo.',
    ),
  ]) {
    testWidgets('mostra e anuncia ${failure.runtimeType}', (tester) async {
      useScreen(tester);
      final heard = listenAnnouncements(tester);
      fakes.writer.failure = failure;
      await chooseTwo(tester);
      await tap(tester, 'Unir 2 PDFs');

      expect(find.text(message), findsOneWidget);
      expect(heard, contains(message));
      expect(find.text('Tentar de novo'), findsOneWidget);
    });
  }

  testWidgets('o cabeçalho usa a cor do PDF', (tester) async {
    useScreen(tester);
    await pumpMerge(tester, fakes);

    final title = tester.element(find.text('Unir PDFs'));
    expect(title.colors.plate, AppColors.light.pdfPlate);
  });

  testWidgets('com Reduzir Movimento, nada fica animando', (tester) async {
    useScreen(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(reduceMotion: true);
    await chooseTwo(tester);
    fakes.writer.gate = Completer<void>();
    await tester.tap(find.text('Unir 2 PDFs'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.text('Cancelar'), findsOneWidget);
    fakes.writer.gate!.complete();
    await tester.pumpAndSettle();
  });

  for (final brightness in Brightness.values) {
    for (final (size, scale) in [
      (const Size(390, 844), 1.0),
      (const Size(320, 568), 1.0),
      (const Size(320, 568), 2.0),
    ]) {
      testWidgets(
        'todos os estados cabem em ${size.width.toInt()} a ${scale}x, '
        '${brightness.name}',
        (tester) async {
          useScreen(
            tester,
            size: size,
            textScale: scale,
            brightness: brightness,
          );
          Future<void> check() async {
            expect(tester.takeException(), isNull);
            await expectLater(tester, meetsGuideline(appliedContrast));
          }

          fakes.picker.picked = [
            fakeFile('relatorio-anual-associacao-de-moradores-2026.pdf'),
            fakeFile('contrato-padaria.pdf'),
            fakeFile('orcamento.pdf'),
          ];
          fakes.reader.features = {PdfFeature.signature, PdfFeature.bookmarks};
          fakes.reader.failures['orcamento.pdf'] = const PdfCorrupted();
          await pumpMerge(tester, fakes, brightness: brightness);
          await check();

          await tap(tester, 'Escolher PDFs');
          await check();

          fakes.writer.gate = Completer<void>();
          if (find.text('Unir 2 PDFs').evaluate().isEmpty) {
            await tester.scrollUntilVisible(
              find.text('Unir 2 PDFs'),
              200,
              scrollable: find.byType(Scrollable).first,
            );
          }
          await tester.ensureVisible(find.text('Unir 2 PDFs'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Unir 2 PDFs'));
          await tester.pump(const Duration(milliseconds: 350));
          await tester.pumpAndSettle();
          expect(find.text('Cancelar'), findsOneWidget);
          await check();

          fakes.writer.failure = const PdfOutOfSpace();
          fakes.writer.gate!.complete();
          await tester.pumpAndSettle();
          await check();

          fakes.writer
            ..failure = null
            ..gate = null;
          await tap(tester, 'Tentar de novo');
          expect(find.text('PDF pronto'), findsOneWidget);
          await check();
        },
      );
    }
  }
}

/// Um seletor que já devolveu os arquivos e ainda os está copiando.
class _CopyingPicker extends FakePdfFilePicker {
  _CopyingPicker() {
    gate = Completer<void>();
  }

  @override
  Future<Result<List<PickedFile>>> pickPdfs({
    PdfProgressListener? onProgress,
    PdfCancellation? cancellation,
  }) {
    onProgress?.call(const PdfProcessing(completed: 1, total: 4));
    return super.pickPdfs(cancellation: cancellation);
  }
}
