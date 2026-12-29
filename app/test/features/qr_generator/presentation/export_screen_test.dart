import 'dart:async';

import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/qr_generator/domain/file_sharer.dart';
import 'package:app/features/qr_generator/domain/qr_content.dart';
import 'package:app/features/qr_generator/domain/qr_exporter.dart';
import 'package:app/features/qr_generator/domain/qr_readability_checker.dart';
import 'package:app/features/qr_generator/domain/qr_style.dart';
import 'package:app/features/qr_generator/presentation/export/export_screen.dart';
import 'package:app/features/qr_generator/presentation/form/qr_form_view_model.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/features/qr_generator/presentation/preview/qr_preview.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:app/shared/widgets/tool_header.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/contrast.dart';
import '../../../support/pump_app.dart';
import '../support/fakes.dart';
import '../support/results.dart';
import 'history_support.dart';

void main() {
  setUpAll(loadAppFont);

  late FakeQrExporter exporter;
  late FakeQrReadabilityChecker checker;
  late FakeFileSharer sharer;

  setUp(() {
    exporter = FakeQrExporter();
    checker = FakeQrReadabilityChecker();
    sharer = FakeFileSharer();
  });

  Future<void> pump(
    WidgetTester tester, {
    Brightness brightness = Brightness.light,
    QrContent? content,
    QrStyle style = const QrStyle(),
    Future<bool> Function()? onExported,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(brightness),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: const [Locale('pt', 'BR')],
        home: ExportScreen(
          data: QrFormResult(content ?? wifi(), fakeMatrix(), style),
          onExported: onExported,
          exporter: exporter,
          checker: checker,
          appearance: FakeQrAppearanceCheck(),
          sharer: sharer,
          files: FakeExportedFiles(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.pumpAndSettle();
    await tester.tap(find.text(text));
  }

  testWidgets('escolhe a largura, exporta e mostra Pronto', (tester) async {
    useScreen(tester);
    await pump(tester);
    expect(find.text('Wi-Fi, WPA'), findsOneWidget);
    expect(find.textContaining('consegue ver a senha'), findsOneWidget);
    expect(find.textContaining('senha da padaria'), findsNothing);
    await tap(tester, '2048 px');
    await tap(tester, 'Salvar ou compartilhar');
    await tester.pump();
    await tester.pump();
    expect(exporter.requests.single.width, 2048);
    expect(find.text('Pronto'), findsOneWidget);
    expect(
      tester.widget<PrimaryButton>(find.byType(PrimaryButton)).done,
      isTrue,
    );
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();
    expect(find.text('Salvar ou compartilhar'), findsOneWidget);
  });

  testWidgets('SVG não pede largura', (tester) async {
    useScreen(tester);
    await pump(tester, content: link());
    expect(find.text('Largura'), findsOneWidget);
    await tap(tester, 'SVG, para gráfica, em qualquer tamanho');
    await tester.pumpAndSettle();
    expect(find.text('Largura'), findsNothing);
    expect(find.textContaining('senha'), findsNothing);
  });

  testWidgets('andamento depois de 300 ms', (tester) async {
    useScreen(tester);
    exporter.gate = Completer();
    await pump(tester);
    await tap(tester, 'Salvar ou compartilhar');
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Preparando o PNG'), findsNothing);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Preparando o PNG'), findsOneWidget);
    expect(find.textContaining('a exportação é cancelada'), findsOneWidget);
    exporter.gate!.complete();
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('ilegível avisa e oferece a escolha', (tester) async {
    useScreen(tester);
    checker.readable = false;
    await pump(tester);
    await tap(tester, 'Salvar ou compartilhar');
    await tester.pumpAndSettle();
    expect(find.textContaining('pode não ser lido'), findsOneWidget);
    expect(sharer.shared, isEmpty);
    // O código fica sob o cabeçalho porque a tela rolou até o aviso: voltando
    // a rolagem, ele aparece inteiro.
    final header = tester.getBottomLeft(find.byType(ToolHeader)).dy;
    final preview = find.byType(QrPreview);
    expect(tester.getTopLeft(preview).dy, lessThan(header));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 1000));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(preview).dy, greaterThanOrEqualTo(header));
    sharer.outcome = ShareOutcome.cancelled;
    await tap(tester, 'Exportar mesmo assim');
    await tester.pumpAndSettle();
    expect(sharer.shared, hasLength(1));
    expect(find.text('Salvar ou compartilhar'), findsOneWidget);
  });

  // Cada aviso que surge tem de ficar à vista, qualquer que seja a tela.
  for (final (size, scale) in [
    (const Size(320, 568), 1.0),
    (const Size(375, 667), 1.0),
    (const Size(375, 812), 1.3),
    (const Size(390, 844), 1.0),
    (const Size(320, 568), 2.0),
  ]) {
    for (final (name, text) in [
      ('falha', 'falta espaço'),
      ('ilegível', 'pode não ser lido'),
      ('histórico', 'não deu para guardar'),
      ('sem conferência', 'Não deu para conferir'),
      ('andamento', 'a exportação é cancelada'),
    ]) {
      testWidgets('aviso de $name à vista em ${size.width.toInt()} x '
          '${size.height.toInt()}, fonte $scale', (tester) async {
        useScreen(tester, size: size, textScale: scale);
        if (name == 'falha') exporter.failure = const ExportOutOfSpace();
        if (name == 'ilegível') checker.readable = false;
        if (name == 'sem conferência') {
          checker.failure = const ReadabilityUnavailable();
        }
        if (name == 'andamento') exporter.gate = Completer();
        await pump(tester, onExported: () async => name != 'histórico');

        await tap(tester, 'Salvar ou compartilhar');
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump();

        final view = tester.getRect(find.byType(SingleChildScrollView).first);
        final notice = tester.getRect(find.textContaining(text));
        expect(notice.top, greaterThanOrEqualTo(view.top - 0.5));
        expect(notice.bottom, lessThanOrEqualTo(view.bottom + 0.5));
        exporter.gate?.complete();
        await tester.pumpAndSettle(const Duration(seconds: 2));
      });
    }
  }

  testWidgets('avisa o contraste baixo antes de exportar', (tester) async {
    useScreen(tester, size: const Size(390, 1600));
    await pump(
      tester,
      style: QrStyle(codeColor: ok(QrColor.fromHex('#999999'))),
    );
    expect(find.textContaining('Contraste de'), findsOneWidget);
  });

  testWidgets('rede aberta não tem aviso de senha', (tester) async {
    useScreen(tester, size: const Size(390, 1600));
    await pump(
      tester,
      content: ok(
        WifiContent.create(
          ssid: 'Praça',
          security: WifiSecurity.open,
          password: '',
        ),
      ),
    );
    expect(find.textContaining('consegue ver a senha'), findsNothing);
  });

  testWidgets('a maior largura é 4096', (tester) async {
    useScreen(tester, size: const Size(390, 1600));
    await pump(tester);
    await tap(tester, '4096 px');
    await tap(tester, 'Salvar ou compartilhar');
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(exporter.requests.single.width, 4096);
  });

  testWidgets('a falta de espaço é dita', (tester) async {
    useScreen(tester, size: const Size(390, 1600));
    exporter.failure = const ExportOutOfSpace();
    await pump(tester);
    await tap(tester, 'Salvar ou compartilhar');
    await tester.pumpAndSettle();
    expect(find.textContaining('falta espaço'), findsOneWidget);
  });

  testWidgets('o leitor de tela sabe qual opção está escolhida', (
    tester,
  ) async {
    useScreen(tester, size: const Size(390, 1600));
    final semantics = tester.ensureSemantics();
    await pump(tester);
    Matcher selected(bool value) => isSemantics(isSelected: value);
    expect(tester.getSemantics(find.textContaining('PNG, ')), selected(true));
    expect(tester.getSemantics(find.textContaining('SVG, ')), selected(false));
    semantics.dispose();
  });

  testWidgets('Voltar e ajustar fecha a tela', (tester) async {
    useScreen(tester);
    checker.readable = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: const [Locale('pt', 'BR')],
        home: const Scaffold(body: Text('formulário')),
      ),
    );
    unawaited(
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .push(
            MaterialPageRoute<void>(
              builder: (_) => ExportScreen(
                data: QrFormResult(wifi(), fakeMatrix(), const QrStyle()),
                exporter: exporter,
                checker: checker,
                appearance: FakeQrAppearanceCheck(),
                sharer: sharer,
                files: FakeExportedFiles(),
              ),
            ),
          ),
    );
    await tester.pumpAndSettle();
    await tap(tester, 'Salvar ou compartilhar');
    await tester.pumpAndSettle();

    await tap(tester, 'Voltar e ajustar');
    await tester.pumpAndSettle();

    expect(find.byType(ExportScreen), findsNothing);
    expect(find.text('formulário'), findsOneWidget);
  });

  testWidgets('320 x 568 com fonte 200% não estoura', (tester) async {
    useScreen(tester, size: const Size(320, 568), textScale: 2);
    checker.readable = false;
    await pump(tester);
    await tap(tester, 'Salvar ou compartilhar');
    await tester.pumpAndSettle();
    await tap(tester, 'Exportar mesmo assim');
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
    expect(sharer.shared, hasLength(1));
  });

  testWidgets('falha com tentar de novo', (tester) async {
    useScreen(tester);
    sharer.failure = const SharingUnavailable();
    await pump(tester);
    await tap(tester, 'Salvar ou compartilhar');
    await tester.pumpAndSettle();
    expect(find.textContaining('compartilhamento'), findsOneWidget);
    expect(find.text('Tentar de novo'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    for (final (width, scale) in [(320.0, 2.0), (390.0, 1.0)]) {
      testWidgets('${brightness.name}, $width, fonte $scale', (tester) async {
        useScreen(
          tester,
          // Alta, para nenhum alvo ser medido cortado pela rolagem.
          size: Size(width, 2400),
          textScale: scale,
          brightness: brightness,
        );
        checker.readable = false;
        await pump(tester, brightness: brightness);
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(appliedContrast));
        await tap(tester, 'Salvar ou compartilhar');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(appliedContrast));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      });
    }
  }
}
