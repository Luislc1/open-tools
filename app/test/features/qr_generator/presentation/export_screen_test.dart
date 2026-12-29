import 'dart:async';

import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/qr_generator/domain/file_sharer.dart';
import 'package:app/features/qr_generator/domain/qr_content.dart';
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
          data: QrFormResult(content ?? wifi(), fakeMatrix(), const QrStyle()),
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
