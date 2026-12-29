import 'dart:async';

import 'package:app/features/qr_generator/domain/qr_style.dart';
import 'package:app/features/qr_generator/presentation/form/qr_form_values.dart';
import 'package:app/features/qr_generator/presentation/form/qr_form_view_model.dart';
import 'package:app/features/qr_generator/presentation/preview/qr_preview.dart';
import 'package:app/features/qr_generator/presentation/preview/reading_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/pump_app.dart';
import '../support/fakes.dart';
import '../support/results.dart';
import 'support.dart';

const _ok = 'Leitura conferida neste aparelho';
const _unreadable =
    'Este código pode não ser lido. Aumente o contraste ou tire o logo.';
const _unavailable =
    'Não deu para conferir a leitura neste aparelho. Teste com a câmera antes '
    'de imprimir.';
const _link = QrFormValues(type: QrFormType.link, link: 'exemplo.com');

QrStyle _code(String hex) => QrStyle(codeColor: ok(QrColor.fromHex(hex)));

void main() {
  setUpAll(loadAppFont);

  const wait = ReadingCheck.delay;

  group('na tela de criação', () {
    Future<void> pump(
      WidgetTester tester,
      FakeQrAppearanceCheck check, {
      QrFormValues values = _link,
      QrStyle? style,
    }) async {
      useScreen(tester);
      await pumpForm(
        tester,
        FakeQrEncoder(),
        check: check,
        values: values,
        onCustomize: (_, _, _) async => style,
      );
    }

    testWidgets('confere depois de uma pausa e confirma', (tester) async {
      final check = FakeQrAppearanceCheck();
      await pump(tester, check);

      await tester.pump(wait - const Duration(milliseconds: 1));
      expect(check.requests, isEmpty);
      expect(find.text(_ok), findsNothing);

      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump();
      expect(check.requests.single.expectedText, 'https://exemplo.com');
      expect(find.text(_ok), findsOneWidget);
    });

    testWidgets('a confirmação só é anunciada quando o resultado muda', (
      tester,
    ) async {
      final check = FakeQrAppearanceCheck();
      await pump(tester, check);
      Future<List<String>> type(String address) async {
        await enter(tester, 'Endereço', address);
        await tester.pump(QrFormViewModel.previewDelay);
        await tester.pump(wait);
        await tester.pumpAndSettle();
        return [for (final a in tester.takeAnnouncements()) a.message];
      }

      expect(await type('exemplo.org'), [_ok]);
      expect(await type('exemplo.net'), isEmpty);
      expect(await type('exemplo.dev'), isEmpty);
      check.readable = false;
      expect(await type('exemplo.com.br'), [_unreadable]);
      expect(await type('exemplo.app'), isEmpty);
      check.readable = true;
      expect(await type('exemplo.info'), [_ok]);
    });

    testWidgets('a espera do resultado não muda o tamanho da prévia', (
      tester,
    ) async {
      useScreen(tester, size: const Size(375, 812));
      await pumpForm(
        tester,
        FakeQrEncoder(),
        values: const QrFormValues.contact(name: 'Ana Lima'),
      );
      await enter(tester, 'Telefone', '+55 11 5550-1234');
      await tester.pump(QrFormViewModel.previewDelay);
      final before = tester.getSize(find.byType(QrPreview));

      await tester.pump(wait);
      await tester.pumpAndSettle();

      expect(find.text(_ok), findsOneWidget);
      expect(
        tester.getSize(find.byType(QrPreview)).width,
        closeTo(before.width, 0.5),
      );
    });

    testWidgets('código ilegível avisa e não bloqueia a exportação', (
      tester,
    ) async {
      await pump(tester, FakeQrAppearanceCheck()..readable = false);

      await tester.pump(wait);
      await tester.pump();

      expect(find.text(_unreadable), findsOneWidget);
      expect(exportButton(tester).onPressed, isNotNull);
    });

    testWidgets('conferência indisponível é dita e permite exportar', (
      tester,
    ) async {
      await pump(tester, FakeQrAppearanceCheck()..unavailable = true);

      await tester.pump(wait);
      await tester.pump();

      expect(find.text(_unavailable), findsOneWidget);
      expect(exportButton(tester).onPressed, isNotNull);
    });

    testWidgets('"lida" não esconde o aviso de contraste', (tester) async {
      final check = FakeQrAppearanceCheck();
      await pump(tester, check, style: _code('#7C93E8'));
      await tester.pump(wait);
      await tester.pump();

      await tester.tap(find.bySemanticsLabel(RegExp('^Código')));
      await tester.pump();
      expect(find.text(_ok), findsNothing, reason: 'resultado antigo');
      await tester.pump(wait);
      await tester.pump();

      expect(
        find.text('Contraste de 2,9 para 1, pode não ser lido'),
        findsOneWidget,
      );
      expect(find.text(_ok), findsNothing);
      expect(check.requests.last.style.codeColor.hex, '#7C93E8');
    });

    testWidgets('sair da tela durante a conferência não quebra', (
      tester,
    ) async {
      final check = FakeQrAppearanceCheck()..gate = Completer<void>();
      await pump(tester, check);
      await tester.pump(wait);

      await tester.pumpWidget(const SizedBox());
      check.gate!.complete();
      await tester.pumpAndSettle();

      expect(check.requests, hasLength(1));
    });
  });

  group('ordem', () {
    QrFormViewModel viewModel(FakeQrAppearanceCheck check) =>
        QrFormViewModel(FakeQrEncoder(), check, initialValues: _link);

    testWidgets('uma por vez, e o resultado antigo é descartado', (
      tester,
    ) async {
      final check = FakeQrAppearanceCheck()
        ..readable = false
        ..gate = Completer<void>();
      final model = viewModel(check);
      await tester.pump(wait);
      expect(check.requests, hasLength(1));

      check.readable = true;
      model.edit(QrInput.link, 'exemplo.org');
      await tester.pump(QrFormViewModel.previewDelay);
      await tester.pump(wait);
      expect(check.requests, hasLength(1), reason: 'espera a primeira');

      final first = check.gate!;
      check.gate = null;
      first.complete();
      await tester.pump();

      expect(check.requests.map((r) => r.expectedText), [
        'https://exemplo.com',
        'https://exemplo.org',
      ]);
      expect(check.maxRunning, 1);
      expect(model.reading, QrReading.readable);
      model.dispose();
    });

    testWidgets('mudança durante a conferência ainda respeita a pausa', (
      tester,
    ) async {
      final check = FakeQrAppearanceCheck()..gate = Completer<void>();
      final model = viewModel(check);
      await tester.pump(wait);

      model.edit(QrInput.link, 'exemplo.org');
      await tester.pump(QrFormViewModel.previewDelay);
      check.gate!.complete();
      await tester.pump();
      expect(check.requests, hasLength(1));
      expect(model.reading, QrReading.none);

      await tester.pump(wait);
      expect(check.requests, hasLength(2));
      expect(model.reading, QrReading.readable);
      model.dispose();
    });

    testWidgets('mudanças seguidas viram uma conferência', (tester) async {
      final check = FakeQrAppearanceCheck();
      final model = viewModel(check);

      for (final address in ['exemplo.net', 'exemplo.org', 'exemplo.dev']) {
        model.edit(QrInput.link, address);
        await tester.pump(QrFormViewModel.previewDelay);
      }
      await tester.pump(wait);

      expect(check.requests.single.expectedText, 'https://exemplo.dev');
      model.dispose();
    });

    testWidgets('sem código não há conferência nem resultado', (tester) async {
      final check = FakeQrAppearanceCheck();
      final model = viewModel(check);
      await tester.pump(wait);
      expect(model.reading, QrReading.readable);

      model.edit(QrInput.link, '');

      expect(model.reading, QrReading.none);
      await tester.pump(wait);
      expect(check.requests, hasLength(1));
      model.dispose();
    });
  });
}
