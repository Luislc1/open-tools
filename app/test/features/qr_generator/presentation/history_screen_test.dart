import 'dart:async';

import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/qr_generator/domain/history_repository.dart';
import 'package:app/features/qr_generator/presentation/history/history_changes.dart';
import 'package:app/features/qr_generator/presentation/history/history_screen.dart';
import 'package:app/features/qr_generator/presentation/history/history_section.dart';
import 'package:app/features/qr_generator/presentation/history/history_view_model.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/shared/theme/tokens.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/contrast.dart';
import '../../../support/fake_tool_module.dart';
import '../../../support/pump_app.dart';
import '../support/fakes.dart';
import 'history_support.dart';

void main() {
  setUpAll(loadAppFont);

  late FlakyHistoryRepository repository;
  late FakeHistoryPreference preference;
  late List<HistoryReopen> opened;
  late int created;

  setUp(() {
    repository = FlakyHistoryRepository();
    preference = FakeHistoryPreference();
    opened = [];
    created = 0;
  });

  Future<void> pump(
    WidgetTester tester, {
    Brightness brightness = Brightness.light,
    int pageSize = 30,
    DateTime Function()? now,
    bool settle = true,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(brightness),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: const [Locale('pt', 'BR')],
        home: QrHistoryScreen(
          repository: repository,
          preference: preference,
          encoder: FakeQrEncoder(),
          changes: HistoryChanges(),
          onCreate: (_) => created++,
          onOpen: (_, reopen) => opened.add(reopen),
          now: now ?? () => today,
          pageSize: pageSize,
        ),
      ),
    );
    if (settle) await tester.pumpAndSettle();
  }

  void seedAll() {
    seed(repository, wifi());
    seed(repository, link());
    seed(repository, contact(), daysAgo: 1);
    seed(repository, note('Volto às 14h'), daysAgo: 4);
    seed(repository, note('Pedido 42 pronto'), daysAgo: 50);
  }

  testWidgets('lista por dia, com o tipo de cada item', (tester) async {
    useScreen(tester, size: const Size(390, 1200));
    seedAll();
    await pump(tester);
    for (final text in [
      'Hoje',
      'Ontem',
      'Últimos 7 dias',
      'Novembro de 2026',
      'Padaria Sol Nascente',
      'Wi-Fi, senha não guardada',
      'Ana Lima',
      'Fica só neste aparelho.',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.textContaining('senha da padaria'), findsNothing);
    // Miniatura em todos, menos na rede.
    expect(
      find.byWidgetPredicate(
        (w) => w is CustomPaint && '${w.painter?.runtimeType}' == 'QrPainter',
      ),
      findsNWidgets(4),
    );

    await tester.tap(find.text('Ana Lima'));
    await tester.pumpAndSettle();
    expect(opened.single.entry.content.title, 'Ana Lima');
  });

  testWidgets('vazio oferece criar', (tester) async {
    useScreen(tester);
    await pump(tester);
    expect(find.text('Nenhum código ainda'), findsOneWidget);
    expect(find.text('Apagar tudo'), findsNothing);
    await tester.tap(find.text('Criar QR Code'));
    expect(created, 1);
  });

  testWidgets('desligado e vazio oferece ligar', (tester) async {
    useScreen(tester);
    preference.enabled = false;
    await pump(tester);
    expect(find.text('O histórico está desligado'), findsOneWidget);
    await tester.tap(find.text('Ligar histórico'));
    await tester.pumpAndSettle();
    expect(preference.enabled, isTrue);
    expect(find.text('Nenhum código ainda'), findsOneWidget);
  });

  testWidgets('desligado com itens diz que eles continuam', (tester) async {
    useScreen(tester);
    preference.enabled = false;
    seedAll();
    await pump(tester);
    expect(find.textContaining('continuam'), findsOneWidget);
    expect(find.text('Padaria Sol Nascente'), findsOneWidget);
    await tester.tap(find.text('Ligar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('está desligado'), findsNothing);
  });

  testWidgets('erro de leitura com tentar de novo', (tester) async {
    useScreen(tester);
    repository.failure = const HistoryReadFailed();
    await pump(tester);
    expect(find.textContaining('Não deu para abrir'), findsOneWidget);
    repository.failure = null;
    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();
    expect(find.text('Nenhum código ainda'), findsOneWidget);
  });

  testWidgets('arrastar mostra Apagar, que apaga o item', (tester) async {
    useScreen(tester);
    seedAll();
    await pump(tester);
    expect(find.text('Apagar'), findsNothing);
    await tester.drag(find.text('Ana Lima'), const Offset(-200, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apagar'));
    await tester.pumpAndSettle();
    expect(find.text('Ana Lima'), findsNothing);
    expect(repository.entries, hasLength(4));
  });

  testWidgets('o leitor de tela tem a ação Apagar no item', (tester) async {
    useScreen(tester);
    final semantics = tester.ensureSemantics();
    seed(repository, contact());
    await pump(tester);
    final node = tester.getSemantics(find.text('Ana Lima'));
    const action = CustomSemanticsAction(label: 'Apagar');
    expect(
      node,
      matchesSemantics(
        label: 'Ana Lima\nContato',
        isButton: true,
        isFocusable: true,
        hasTapAction: true,
        hasFocusAction: true,
        customActions: [action],
      ),
    );
    tester.binding.performSemanticsAction(
      SemanticsActionEvent(
        type: SemanticsAction.customAction,
        viewId: tester.view.viewId,
        nodeId: node.id,
        arguments: CustomSemanticsAction.getIdentifier(action),
      ),
    );
    await tester.pumpAndSettle();
    expect(repository.entries, isEmpty);
    semantics.dispose();
  });

  testWidgets('falha ao apagar avisa e mantém a lista', (tester) async {
    useScreen(tester);
    repository.deleteFails = true;
    seed(repository, contact());
    await pump(tester);
    await tester.drag(find.text('Ana Lima'), const Offset(-200, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apagar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('A lista foi atualizada'), findsOneWidget);
    expect(find.text('Ana Lima'), findsOneWidget);
  });

  testWidgets('apagar tudo pede confirmação', (tester) async {
    useScreen(tester);
    seedAll();
    await pump(tester);
    await tester.tap(find.text('Apagar tudo'));
    await tester.pumpAndSettle();
    expect(find.text('Apagar os 5 códigos?'), findsOneWidget);
    await tester.tap(find.text('Manter'));
    await tester.pumpAndSettle();
    expect(repository.entries, hasLength(5));

    await tester.tap(find.text('Apagar tudo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apagar tudo').last);
    await tester.pumpAndSettle();
    expect(repository.entries, isEmpty);
    expect(find.text('Nenhum código ainda'), findsOneWidget);
  });

  testWidgets('rolar pede as páginas seguintes', (tester) async {
    useScreen(tester, size: const Size(390, 600));
    for (var i = 0; i < 25; i++) {
      seed(repository, note('nota $i'));
    }
    await pump(tester, pageSize: 10);
    await tester.scrollUntilVisible(
      find.text('Fica só neste aparelho.'),
      300,
      maxScrolls: 50,
    );
    expect(find.text('nota 24'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    for (final width in [320.0, 390.0]) {
      testWidgets('${brightness.name}, $width, fonte 200%', (tester) async {
        useScreen(
          tester,
          size: Size(width, 844),
          textScale: 2,
          brightness: brightness,
        );
        preference.enabled = false;
        seedAll();
        await pump(tester, brightness: brightness);
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(appliedContrast));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      });
    }
  }

  Future<void> tapTwice(WidgetTester tester, Offset point, int gap) async {
    await tester.tapAt(point);
    await tester.pump();
    await tester.pump(Duration(milliseconds: gap));
    await tester.tapAt(point);
    await tester.pumpAndSettle();
  }

  for (final size in [const Size(320, 568), const Size(390, 844)]) {
    for (final gap in [40, 120, 180]) {
      final name = '${size.width.toInt()}, com ${gap}ms';
      testWidgets('Apagar tudo: toque duplo em "Manter" não passa ($name)', (
        tester,
      ) async {
        useScreen(tester, size: size);
        for (var i = 0; i < 12; i++) {
          seed(repository, note('nota $i'));
        }
        await pump(tester);
        await tester.tap(find.text('Apagar tudo'));
        await tester.pumpAndSettle();

        await tapTwice(tester, tester.getCenter(find.text('Manter')), gap);

        expect(opened, isEmpty);
        expect(repository.entries, hasLength(12));
      });

      testWidgets('Apagar tudo: toque duplo só apaga ($name)', (tester) async {
        useScreen(tester, size: size);
        seedAll();
        await pump(tester);
        await tester.tap(find.text('Apagar tudo'));
        await tester.pumpAndSettle();

        await tapTwice(
          tester,
          tester.getCenter(find.text('Apagar tudo').last),
          gap,
        );

        expect(repository.entries, isEmpty);
        expect(created, 0);
        expect(opened, isEmpty);
      });

      testWidgets('Perfil: toque duplo no painel não passa ($name)', (
        tester,
      ) async {
        useScreen(tester, size: size);
        seedAll();
        await pumpApp(
          tester,
          modules: [
            FakeToolModule(
              historySectionBuilder: (_) => HistorySection(
                repository: repository,
                preference: preference,
                changes: HistoryChanges(),
              ),
            ),
          ],
        );
        await tester.tap(tab('Perfil'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Apagar histórico'),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.ensureVisible(find.text('Apagar histórico'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Apagar histórico'));
        await tester.pumpAndSettle();

        // Sobre a barra de abas, que o painel cobre.
        final keep = tester.getCenter(find.text('Manter'));
        await tapTwice(tester, keep, gap);

        expect(selectedTab(tester), 2);
        expect(preference.enabled, isTrue);
        expect(repository.entries, hasLength(5));
      });
    }
  }

  testWidgets('depois de fechar o painel, a lista volta a responder', (
    tester,
  ) async {
    useScreen(tester);
    seed(repository, contact());
    await pump(tester);
    await tester.tap(find.text('Apagar tudo'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 60));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ana Lima'));
    await tester.pumpAndSettle();

    expect(opened, hasLength(1));
  });

  for (final (from, to) in [
    (Brightness.light, Brightness.dark),
    (Brightness.dark, Brightness.light),
  ]) {
    testWidgets('o painel aberto acompanha o tema, de ${from.name}', (
      tester,
    ) async {
      useScreen(tester, brightness: from);
      seedAll();
      await pumpApp(
        tester,
        modules: [
          FakeToolModule(
            historyBuilder: (_) => QrHistoryScreen(
              repository: repository,
              preference: preference,
              encoder: FakeQrEncoder(),
              changes: HistoryChanges(),
              onCreate: (_) {},
              onOpen: (_, _) {},
              now: () => today,
            ),
          ),
        ],
      );
      await tester.tap(tab('Histórico'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apagar tudo'));
      await tester.pumpAndSettle();

      tester.platformDispatcher.platformBrightnessTestValue = to;
      await tester.pumpAndSettle();

      final colors = to == Brightness.dark ? AppColors.dark : AppColors.light;
      final panel = tester.widget<Material>(
        find
            .ancestor(
              of: find.text('Apagar os 5 códigos?'),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(panel.color, colors.background);
      await expectLater(tester, meetsGuideline(appliedContrast));
    });
  }

  Future<void> clearAll(WidgetTester tester) async {
    await tester.tap(find.text('Apagar tudo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apagar tudo').last);
    await tester.pumpAndSettle();
  }

  testWidgets('apagar tudo que falhou com a lista vazia: repete só depois de '
      'confirmar', (tester) async {
    useScreen(tester);
    seed(repository, contact());
    await pump(tester);
    // Os itens saem, mas um logo fica: o repositório devolve falha.
    repository.clearFails = true;
    repository.entries.clear();
    await clearAll(tester);
    expect(find.textContaining('Tente de novo'), findsOneWidget);
    repository.clearFails = false;

    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();
    expect(find.text('Apagar todos os códigos?'), findsOneWidget);
    expect(repository.clearCalls, 1, reason: 'nada antes de confirmar');
    await tester.tap(find.text('Manter'));
    await tester.pumpAndSettle();
    expect(repository.clearCalls, 1);

    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apagar tudo'));
    await tester.pumpAndSettle();
    expect(repository.clearCalls, 2);
    expect(find.text('Tentar de novo'), findsNothing);
  });

  testWidgets('apagar um item e não conseguir reler: o único "Tentar de novo" '
      'só lê', (tester) async {
    useScreen(tester);
    seed(repository, contact());
    seed(repository, link());
    await pump(tester);
    repository.deleteFails = true;
    repository.failure = const HistoryReadFailed();
    await tester.drag(find.text('Ana Lima'), const Offset(-200, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apagar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Não deu para abrir'), findsOneWidget);
    expect(find.text('Tentar de novo'), findsOneWidget);
    repository.failure = null;

    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();

    expect(repository.clearCalls, 0);
    expect(repository.entries, hasLength(2));
    expect(find.text('Ana Lima'), findsOneWidget);
  });

  testWidgets('falha ao apagar um item nunca oferece apagar tudo', (
    tester,
  ) async {
    useScreen(tester);
    seed(repository, contact());
    await pump(tester);
    repository.deleteFails = true;
    repository.entries.clear();
    await tester.drag(find.text('Ana Lima'), const Offset(-200, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apagar'));
    await tester.pumpAndSettle();

    expect(find.textContaining('A lista foi atualizada'), findsOneWidget);
    expect(find.text('Tentar de novo'), findsNothing);
    expect(repository.clearCalls, 0);
  });

  testWidgets('voltar ao app em outro dia reagrupa', (tester) async {
    useScreen(tester);
    var now = today;
    seed(repository, contact());
    await pump(tester, now: () => now);
    expect(find.text('Hoje'), findsOneWidget);

    now = today.add(const Duration(days: 1));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.text('Ontem'), findsOneWidget);
  });

  testWidgets('o carregando só aparece depois de 300 ms', (tester) async {
    useScreen(tester);
    repository.gate = Completer();
    await pump(tester, settle: false);
    await tester.pump(const Duration(milliseconds: 299));
    expect(find.text('Carregando o histórico'), findsNothing);
    await tester.pump(const Duration(milliseconds: 2));
    expect(find.text('Carregando o histórico'), findsOneWidget);
    repository.gate!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('depois de uma falha, a página só é pedida pelo botão', (
    tester,
  ) async {
    useScreen(tester, size: const Size(390, 1600));
    for (var i = 0; i < 12; i++) {
      seed(repository, note('nota $i'));
    }
    repository.nextPageFails = true;
    await pump(tester, pageSize: 10);
    final calls = repository.listCalls;

    await tester.drag(find.byType(ListView), const Offset(0, -100));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, 100));
    await tester.pumpAndSettle();

    expect(find.textContaining('mais antigos'), findsOneWidget);
    expect(repository.listCalls, calls);
  });

  testWidgets('o rodapé só aparece no fim da lista', (tester) async {
    useScreen(tester, size: const Size(390, 1600));
    for (var i = 0; i < 12; i++) {
      seed(repository, note('nota $i'));
    }
    // A segunda página falha: a lista não está no fim.
    repository.nextPageFails = true;
    await pump(tester, pageSize: 10);
    expect(find.text('Fica só neste aparelho.'), findsNothing);

    repository.nextPageFails = false;
    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();
    expect(find.text('Fica só neste aparelho.'), findsOneWidget);
  });

  testWidgets('o leitor de tela lê o endereço sem as quebras invisíveis', (
    tester,
  ) async {
    useScreen(tester);
    final semantics = tester.ensureSemantics();
    seed(repository, link('padaria.example/pao'));
    await pump(tester);

    expect(
      find.semantics.byPredicate(
        (node) => node.label.contains('padaria.example/pao\nLink'),
      ),
      findsOne,
    );
    semantics.dispose();
  });

  testWidgets('com Reduzir Movimento, o arrastar assenta sem animação', (
    tester,
  ) async {
    useScreen(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(reduceMotion: true);
    seed(repository, contact());
    await pump(tester);

    await tester.drag(find.text('Ana Lima'), const Offset(-80, 0));
    await tester.pump();

    expect(find.text('Apagar'), findsOneWidget);
    expect(tester.getTopRight(find.text('Apagar')).dx, lessThanOrEqualTo(390));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a seção do Perfil desliga, avisa e apaga', (tester) async {
    useScreen(tester, size: const Size(390, 1400));
    final semantics = tester.ensureSemantics();
    final changes = HistoryChanges();
    seedAll();
    await pumpApp(
      tester,
      modules: [
        FakeToolModule(
          historySectionBuilder: (_) => HistorySection(
            repository: repository,
            preference: preference,
            changes: changes,
          ),
        ),
      ],
    );
    await tester.tap(tab('Perfil'));
    await tester.pumpAndSettle();

    final toggle = find.text('Guardar neste aparelho');
    expect(
      tester.getSemantics(toggle),
      matchesSemantics(
        label: 'Guardar neste aparelho',
        isButton: true,
        isFocusable: true,
        hasToggledState: true,
        isToggled: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    );
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(preference.enabled, isFalse);
    expect(repository.entries, hasLength(5));
    expect(find.textContaining('não apaga'), findsOneWidget);

    await tester.tap(find.text('Apagar histórico'));
    await tester.pumpAndSettle();
    // Nada é apagado antes de confirmar.
    expect(find.text('Apagar o histórico?'), findsOneWidget);
    expect(repository.entries, hasLength(5));
    await tester.tap(find.text('Manter'));
    await tester.pumpAndSettle();
    expect(repository.entries, hasLength(5));

    await tester.tap(find.text('Apagar histórico'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apagar histórico').last);
    await tester.pumpAndSettle();
    expect(repository.entries, isEmpty);
    expect(find.text('Histórico apagado.'), findsOneWidget);
    await expectLater(tester, meetsGuideline(appliedContrast));
    semantics.dispose();
  });
}
