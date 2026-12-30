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
}
