import 'dart:async';

import 'package:app/features/pdf_tools/domain/image_pdf_builder.dart';
import 'package:app/features/pdf_tools/domain/pdf_reader.dart';
import 'package:app/shared/widgets/privacy_cover.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'images/images_support.dart';
import 'merge/merge_support.dart';
import 'organize/organize_support.dart';
import 'split/split_support.dart';

void main() {
  final cover = find.byKey(PrivacyCover.coverKey);

  Future<void> expectCover(
    WidgetTester tester,
    Matcher matcher, {
    required String reason,
  }) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(cover, matcher, reason: reason);
    if (cover.evaluate().isNotEmpty) {
      expect(
        tester.getSize(cover),
        tester.view.physicalSize / tester.view.devicePixelRatio,
      );
    }
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(cover, findsNothing, reason: reason);
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.pumpAndSettle();
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  for (final (name, pump, choose, generate) in [
    (
      'unir',
      (WidgetTester tester) => pumpMerge(tester, MergeFakes()),
      'Escolher PDFs',
      'Unir 2 PDFs',
    ),
    (
      'dividir',
      (WidgetTester tester) => pumpSplit(tester, SplitFakes()),
      'Escolher PDF',
      null,
    ),
    (
      'organizar',
      (WidgetTester tester) => pumpOrganize(tester, OrganizeFakes()),
      'Escolher PDF',
      null,
    ),
    (
      'imagens',
      (WidgetTester tester) => pumpImages(tester, ImagesFakes()),
      'Escolher na galeria',
      'Criar PDF com 2 imagens',
    ),
  ]) {
    testWidgets('$name cobre a tela enquanto há arquivo', (tester) async {
      await pump(tester);
      await expectCover(tester, findsNothing, reason: 'nada escolhido');

      await tap(tester, choose);
      await expectCover(tester, findsOneWidget, reason: 'arquivo escolhido');

      if (generate != null) {
        await tap(tester, generate);
        expect(find.text('Salvar ou compartilhar'), findsOneWidget);
        await expectCover(tester, findsOneWidget, reason: 'arquivo gerado');
      }
    });
  }

  // Sem arquivo na tela ainda, ou já fora dela: cada caso depende de uma parte
  // do que liga a capa.
  for (final (name, pump, choose) in [
    (
      'unir',
      (WidgetTester tester, Completer<void>? gate) {
        final fakes = MergeFakes();
        fakes.reader.gate = gate;
        for (final file in fakes.picker.picked) {
          fakes.reader.failures[file.name] = const PdfCorrupted();
        }
        return pumpMerge(tester, fakes);
      },
      'Escolher PDFs',
    ),
    (
      'dividir',
      (WidgetTester tester, Completer<void>? gate) {
        final fakes = SplitFakes();
        fakes.reader.gate = gate;
        fakes.reader.failures['contrato-padaria.pdf'] = const PdfCorrupted();
        return pumpSplit(tester, fakes);
      },
      'Escolher PDF',
    ),
    (
      'organizar',
      (WidgetTester tester, Completer<void>? gate) {
        final fakes = OrganizeFakes();
        fakes.reader.gate = gate;
        fakes.reader.failures['apostila-pao.pdf'] = const PdfCorrupted();
        return pumpOrganize(tester, fakes);
      },
      'Escolher PDF',
    ),
    (
      'imagens',
      (WidgetTester tester, Completer<void>? gate) {
        final fakes = ImagesFakes();
        fakes.builder.gate = gate;
        for (final file in fakes.picker.picked) {
          fakes.builder.unsupported[file.name] =
              UnsupportedImageReason.unsupportedFormat;
        }
        return pumpImages(tester, fakes);
      },
      'Escolher na galeria',
    ),
  ]) {
    testWidgets('$name cobre a tela durante a leitura e com o recusado', (
      tester,
    ) async {
      final gate = Completer<void>();
      await pump(tester, gate);

      await tester.ensureVisible(find.text(choose));
      await tester.tap(find.text(choose));
      // Sem assentar: o andamento fica animando enquanto a leitura não volta.
      await tester.pump(const Duration(milliseconds: 400));
      await expectCover(tester, findsOneWidget, reason: 'leitura em andamento');

      gate.complete();
      await tester.pumpAndSettle();
      await expectCover(tester, findsOneWidget, reason: 'arquivo recusado');
    });
  }
}
