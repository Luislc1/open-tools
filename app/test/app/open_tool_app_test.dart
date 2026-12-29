import 'package:app/app/navigation/glass_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_tool_module.dart';
import '../support/pump_app.dart';

/// O item do menu que mostra [name].
Finder cell(String name) =>
    find.ancestor(of: find.text(name), matching: find.byType(InkWell));

bool opens(WidgetTester tester, String name) =>
    tester.widget<InkWell>(cell(name)).onTap != null;

void main() {
  testWidgets('menu sem módulos lista as planejadas, que não abrem', (
    tester,
  ) async {
    useScreen(tester);
    await pumpApp(tester);

    expect(opens(tester, 'QR Code'), isFalse);
    expect(
      find.descendant(of: cell('QR Code'), matching: find.text('Em breve')),
      findsOneWidget,
    );

    await tester.tap(find.text('QR Code'));
    await tester.pumpAndSettle();
    expect(find.byType(GlassBar), findsOneWidget);
    expect(find.text('Open Tool'), findsOneWidget);
  });

  testWidgets('módulo registrado aparece primeiro e abre sem a barra', (
    tester,
  ) async {
    await pumpApp(tester, modules: const [FakeToolModule()]);

    final tile = find.text('Ferramenta de teste');
    final first = tester.getTopLeft(cell('Ferramenta de teste'));
    final second = tester.getTopLeft(cell('QR Code'));
    expect(first.dy, second.dy);
    expect(first.dx, lessThan(second.dx));

    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.text('Tela de fake'), findsOneWidget);
    expect(find.byType(GlassBar), findsNothing);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(GlassBar), findsOneWidget);
    expect(tile, findsOneWidget);
  });

  testWidgets('módulo registrado substitui o item planejado', (tester) async {
    await pumpApp(
      tester,
      modules: const [FakeToolModule(id: 'qr', title: 'QR Code')],
    );

    expect(find.text('QR Code'), findsOneWidget);
    expect(opens(tester, 'QR Code'), isTrue);
  });

  testWidgets('as abas trocam a tela e indicam a atual', (tester) async {
    await pumpApp(tester);
    expect(selectedTab(tester), 0);

    await tester.tap(tab('Histórico'));
    await tester.pumpAndSettle();
    expect(selectedTab(tester), 1);
    expect(find.text('Nenhum código ainda'), findsOneWidget);

    await tester.tap(tab('Perfil'));
    await tester.pumpAndSettle();
    expect(selectedTab(tester), 2);
    expect(find.text('Seu contato em um código'), findsOneWidget);
  });

  testWidgets('as abas mantêm o estado', (tester) async {
    await pumpApp(
      tester,
      modules: [FakeToolModule(historyBuilder: (_) => const _Counter())],
    );
    tester.view.physicalSize = const Size(400, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpAndSettle();

    double menuOffset() => tester
        .state<ScrollableState>(
          find.descendant(
            of: find.byType(ListView, skipOffstage: false),
            matching: find.byType(Scrollable, skipOffstage: false),
          ),
        )
        .position
        .pixels;

    await tester.drag(find.byType(ListView), const Offset(0, -200));
    await tester.pumpAndSettle();
    final offset = menuOffset();
    expect(offset, greaterThan(0));

    await tester.tap(tab('Histórico'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('toques: 0'));
    await tester.pump();

    await tester.tap(tab('Menu'));
    await tester.pumpAndSettle();
    expect(menuOffset(), offset);

    await tester.tap(tab('Histórico'));
    await tester.pumpAndSettle();
    expect(find.text('toques: 1'), findsOneWidget);
  });

  testWidgets('voltar de uma ferramenta devolve à aba de origem', (
    tester,
  ) async {
    await pumpApp(
      tester,
      modules: [
        FakeToolModule(
          historyBuilder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => context.push('/fake'),
              child: const Text('reabrir'),
            ),
          ),
        ),
      ],
    );
    await tester.tap(tab('Histórico'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('reabrir'));
    await tester.pumpAndSettle();
    expect(find.byType(GlassBar), findsNothing);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(selectedTab(tester), 1);
    expect(find.text('reabrir'), findsOneWidget);
  });

  testWidgets('planejada é anunciada como desativada e sem ação', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester);

    expect(
      tester.getSemantics(find.text('QR Code')),
      isSemantics(
        label: 'QR Code\nEm breve',
        isButton: true,
        hasEnabledState: true,
        isEnabled: false,
        hasTapAction: false,
      ),
    );
    handle.dispose();
  });

  testWidgets('rota desconhecida mostra aviso e volta ao menu', (tester) async {
    await pumpApp(tester);

    GoRouter.of(tester.element(find.byType(ListView))).go('/nada');
    await tester.pumpAndSettle();
    expect(find.text('Página não encontrada.'), findsOneWidget);

    await tester.tap(find.text('Voltar ao menu'));
    await tester.pumpAndSettle();
    expect(find.byType(GlassBar), findsOneWidget);
  });

  testWidgets('textos do sistema em português', (tester) async {
    await pumpApp(tester, modules: const [FakeToolModule()]);
    await tester.tap(find.text('Ferramenta de teste'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Voltar'), findsOneWidget);
  });

  testWidgets('aguenta fonte ampliada em tela estreita', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await pumpApp(tester, modules: const [FakeToolModule()]);
    for (final label in ['Histórico', 'Perfil', 'Menu']) {
      await tester.tap(tab(label));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  });
}

class _Counter extends StatefulWidget {
  const _Counter();

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int _taps = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () => setState(() => _taps++),
          child: Text('toques: $_taps'),
        ),
      ),
    );
  }
}
