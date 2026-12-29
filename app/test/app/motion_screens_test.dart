import 'package:app/app/navigation/glass_bar.dart';
import 'package:app/app/navigation/plate_route.dart';
import 'package:app/core/module/tool_module.dart';
import 'package:app/shared/theme/tokens.dart';
import 'package:app/shared/widgets/line_icon.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:app/shared/widgets/tool_header.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_tool_module.dart';
import '../support/pump_app.dart';

/// Como a tela do módulo: cabeçalho, estado próprio e um botão.
class _Page extends StatefulWidget {
  const _Page();

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  int taps = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        const ToolHeader(title: 'Criar: Link'),
        TextButton(
          onPressed: () => setState(() => taps++),
          child: Text('toques $taps'),
        ),
      ],
    ),
  );
}

final module = FakeToolModule(
  id: 'qr',
  title: 'QR Code',
  shortcuts: [
    ToolShortcut(path: '/qr', label: (_) => 'Link', icon: LineIcons.link),
  ],
  customRoutes: [
    GoRoute(path: '/qr', builder: (context, state) => const _Page()),
  ],
);

final _flip = find.byKey(const ValueKey('plate-flip'));
final _title = find.text('Criar: Link');

void main() {
  setUpAll(loadAppFont);

  const ios = TargetPlatformVariant({TargetPlatform.iOS});

  Future<void> openApp(WidgetTester tester, {bool reduce = false}) async {
    useScreen(tester);
    if (reduce) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(reduceMotion: true);
    }
    await pumpApp(tester, modules: [module]);
  }

  Future<void> tapShortcut(WidgetTester tester) async {
    await tester.tap(find.text('Link'));
    await tester.pump();
    await tester.pump();
  }

  testWidgets('a placa vira, para no alto e a tela entra depois', (
    tester,
  ) async {
    await openApp(tester);
    final brand = tester.getTopLeft(find.text('Open Tool'));

    await tapShortcut(tester);
    await tester.pump(const Duration(milliseconds: 90));
    // Antes dos 90 graus a frente, com o nome; a tela de baixo não se move.
    expect(_flip, findsOneWidget);
    expect(find.text('QR Code'), findsWidgets);
    expect(tester.getTopLeft(find.text('Open Tool').first), brand);

    await tester.pump(const Duration(milliseconds: 180));
    expect(
      find.descendant(of: _flip, matching: _title),
      findsOneWidget,
      reason: 'o verso é o cabeçalho',
    );

    await tester.pumpAndSettle();
    expect(_flip, findsNothing);
    expect(_title, findsOneWidget);
    expect(tester.getTopLeft(find.byType(ToolHeader)), Offset.zero);
  }, variant: ios);

  testWidgets('a virada não bloqueia o toque nem perde o estado', (
    tester,
  ) async {
    await openApp(tester);
    await tapShortcut(tester);
    await tester.pump(const Duration(milliseconds: 50));

    await tester.tap(find.text('toques 0'));
    await tester.pumpAndSettle();

    expect(find.text('toques 1'), findsOneWidget);
  }, variant: ios);

  testWidgets('voltar é o do iOS, com o gesto da borda', (tester) async {
    await openApp(tester);
    await tapShortcut(tester);
    await tester.pumpAndSettle();

    final drag = await tester.startGesture(const Offset(5, 400));
    await drag.moveBy(const Offset(150, 0));
    await tester.pump();
    expect(_flip, findsNothing, reason: 'a placa não desvira');
    expect(tester.getTopLeft(find.byType(ToolHeader)).dx, greaterThan(100));
    await drag.moveBy(const Offset(200, 0));
    await drag.up();
    await tester.pumpAndSettle();

    expect(find.byType(ToolHeader), findsNothing);
    expect(find.text('Open Tool'), findsOneWidget);
  }, variant: ios);

  testWidgets('voltar durante a virada volta', (tester) async {
    await openApp(tester);
    await tapShortcut(tester);
    await tester.pump(const Duration(milliseconds: 100));

    GoRouter.of(tester.element(find.byType(_Page))).pop();
    await tester.pumpAndSettle();

    expect(find.byType(_Page), findsNothing);
    expect(_flip, findsNothing);
  }, variant: ios);

  testWidgets('voltar no meio da virada desfaz de onde está, sem salto', (
    tester,
  ) async {
    await openApp(tester);
    await tapShortcut(tester);
    await tester.pump(const Duration(milliseconds: 450));
    double left() => tester.getTopLeft(find.byType(_Page)).dx;
    expect(left(), 0);

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 8));

    expect(left(), 0);
    expect(_flip, findsOneWidget, reason: 'a placa desvira');
    await tester.pump(const Duration(milliseconds: 150));
    expect(left(), 0);
    expect(_flip, findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(_Page), findsNothing);
    expect(find.text('Open Tool'), findsOneWidget);
  }, variant: ios);

  testWidgets('o leitor de tela alcança a página ainda transparente', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await openApp(tester);
    await tapShortcut(tester);
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.semantics.byLabel('toques 0'), findsOne);
    await tester.pumpAndSettle();
    semantics.dispose();
  }, variant: ios);

  testWidgets('depois de chegar, a duração volta a ser a do iOS', (
    tester,
  ) async {
    await openApp(tester);
    await tapShortcut(tester);
    final route = ModalRoute.of(tester.element(find.byType(_Page)))!;
    expect(route.transitionDuration, AppMotion.flip + AppMotion.flipContent);

    await tester.pumpAndSettle();

    expect(route.transitionDuration, const Duration(milliseconds: 500));
  }, variant: ios);

  test('a entrada da placa mantém redirect e onExit da rota', () {
    String? redirect(BuildContext context, GoRouterState state) => null;
    bool onExit(BuildContext context, GoRouterState state) => true;
    final route = GoRoute(
      path: '/qr',
      redirect: redirect,
      onExit: onExit,
      builder: (context, state) => const _Page(),
    );

    final wrapped = withPlateEntry(route) as GoRoute;

    expect(wrapped.redirect, same(redirect));
    expect(wrapped.onExit, same(onExit));
  });

  testWidgets('com Reduzir Movimento, só 120 ms de transparência', (
    tester,
  ) async {
    await openApp(tester, reduce: true);
    await tapShortcut(tester);
    await tester.pump(const Duration(milliseconds: 60));

    expect(_flip, findsNothing);
    expect(tester.getTopLeft(find.byType(ToolHeader)), Offset.zero);

    await tester.pump(const Duration(milliseconds: 61));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  }, variant: ios);

  testWidgets('a marca da barra corre até a aba, e a tela troca na hora', (
    tester,
  ) async {
    await openApp(tester);
    double left() => tester.getRect(find.byKey(GlassBar.markerKey)).left;
    final start = left();

    await tester.tap(tab('Perfil'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final middle = left();
    expect(selectedTab(tester), 2);
    await tester.pumpAndSettle();

    expect(middle, greaterThan(start));
    expect(middle, lessThan(left()));
    expect(
      tester.getCenter(find.byKey(GlassBar.markerKey)).dx,
      closeTo(tester.getCenter(tab('Perfil')).dx, 0.5),
    );
  });

  testWidgets('com Reduzir Movimento, a marca troca direto', (tester) async {
    await openApp(tester, reduce: true);
    double left() => tester.getRect(find.byKey(GlassBar.markerKey)).left;

    await tester.tap(tab('Perfil'));
    await tester.pump();
    await tester.pump();
    final now = left();
    await tester.pumpAndSettle();

    expect(left(), now);
  });

  group('exportação pronta', () {
    List<MethodCall> haptics(WidgetTester tester) {
      final calls = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate') calls.add(call);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      return calls;
    }

    Widget button({required bool done}) => PrimaryButton(
      label: done ? 'Pronto' : 'Exportar',
      done: done,
      onPressed: () {},
    );

    testWidgets('o visto se desenha em 200 ms, com um toque tátil', (
      tester,
    ) async {
      final calls = haptics(tester);
      await pumpThemed(tester, button(done: false));
      expect(calls, isEmpty);

      await pumpThemed(tester, button(done: true));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      await pumpThemed(tester, button(done: true));

      expect(calls.map((c) => c.arguments), ['HapticFeedbackType.lightImpact']);
    });

    testWidgets('com Reduzir Movimento, o visto já vem pronto', (tester) async {
      haptics(tester);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(reduceMotion: true);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await pumpThemed(tester, button(done: false));

      await pumpThemed(tester, button(done: true));
      await tester.pump();

      expect(find.byType(LineIcon), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });
}
