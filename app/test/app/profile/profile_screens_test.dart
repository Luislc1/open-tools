import 'dart:async';

import 'package:app/app/navigation/glass_bar.dart';
import 'package:app/app/profile/profile.dart';
import 'package:app/app/profile/profile_screen.dart';
import 'package:app/app/settings/theme_preference.dart';
import 'package:app/core/module/tool_module.dart';
import 'package:app/shared/widgets/choice_group.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:app/shared/theme/tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../support/contrast.dart';
import '../../support/fake_profile.dart';
import '../../support/fake_tool_module.dart';
import '../../support/pump_app.dart';

const _ana = Profile(name: 'Ana Lima', phone: '+55 11 5550-1234');

void main() {
  setUpAll(loadAppFont);
  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'Open Tool',
      packageName: 'com.luis.opentool',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });

  Future<FakeProfileRepository> openProfile(
    WidgetTester tester, {
    Profile stored = Profile.empty,
    List<ToolModule> modules = const [],
    FakeThemePreference? theme,
    FakeProfileRepository? repository,
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    final profile = repository ?? FakeProfileRepository(stored);
    useScreen(tester, size: size, textScale: textScale);
    await pumpApp(tester, modules: modules, profile: profile, theme: theme);
    await tester.tap(tab('Perfil'));
    await tester.pumpAndSettle();
    return profile;
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.scrollUntilVisible(
      find.text(text),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.text(text));
    await tester.pumpAndSettle();
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.descendant(
    of: find
        .ancestor(of: find.text(label), matching: find.byType(Column))
        .first,
    matching: find.byType(TextField),
  );

  TextField input(WidgetTester tester, int index) =>
      tester.widgetList<TextField>(find.byType(TextField)).elementAt(index);

  testWidgets('vazio: preenche, salva e mostra o contato', (tester) async {
    final repository = await openProfile(tester);
    expect(find.text('Seu contato em um código'), findsOneWidget);
    expect(find.text('Editar'), findsNothing);

    await tapText(tester, 'Preencher contato');
    expect(find.text('Meu contato'), findsOneWidget);
    expect(find.byType(GlassBar), findsNothing);
    expect(find.text('Apagar meus dados'), findsNothing);
    await tester.enterText(find.byType(TextField).at(0), ' Ana Lima ');
    await tester.enterText(find.byType(TextField).at(1), '+55 11 5550-1234');
    await tapText(tester, 'Salvar');

    expect(repository.stored, _ana);
    expect(find.text('Ana Lima'), findsOneWidget);
    expect(find.text('+55 11 5550-1234'), findsOneWidget);
    expect(find.text('Editar'), findsOneWidget);
    expect(find.byType(GlassBar), findsOneWidget);
  });

  testWidgets('cada campo tem o teclado certo, sem sugestão', (tester) async {
    await openProfile(tester);
    await tapText(tester, 'Preencher contato');

    expect(
      [for (var i = 0; i < 3; i++) input(tester, i).keyboardType],
      [TextInputType.name, TextInputType.phone, TextInputType.emailAddress],
    );
    for (var i = 1; i < 3; i++) {
      expect(input(tester, i).autocorrect, isFalse);
      expect(input(tester, i).enableSuggestions, isFalse);
    }
  });

  testWidgets('formato errado explica, mantém o digitado e não grava', (
    tester,
  ) async {
    final repository = await openProfile(tester);
    await tapText(tester, 'Preencher contato');
    await tester.enterText(find.byType(TextField).at(1), 'abc');
    await tester.enterText(find.byType(TextField).at(2), 'ana@');
    await tapText(tester, 'Salvar');

    expect(find.textContaining('Confira o telefone'), findsOneWidget);
    expect(find.textContaining('Confira o e-mail'), findsOneWidget);
    expect(find.text('abc'), findsOneWidget);
    expect(repository.writes, 0);

    await tester.enterText(find.byType(TextField).at(1), '190');
    await tester.pump();
    expect(find.textContaining('Confira o telefone'), findsNothing);
  });

  testWidgets('voltar sem salvar descarta o que mudou', (tester) async {
    final repository = await openProfile(tester, stored: _ana);
    await tapText(tester, 'Editar');
    await tester.enterText(field('Nome'), 'Outro nome');
    await tester.tap(find.bySemanticsLabel('Voltar'));
    await tester.pumpAndSettle();

    expect(repository.writes, 0);
    expect(find.text('Ana Lima'), findsOneWidget);
    await tapText(tester, 'Editar');
    expect(find.text('Outro nome'), findsNothing);
  });

  /// Toca em "Apagar meus dados" e confirma no painel.
  Future<void> deleteData(WidgetTester tester) async {
    await tapText(tester, 'Apagar meus dados');
    await tester.tap(find.text('Apagar'));
    await tester.pumpAndSettle();
  }

  testWidgets('apagar meus dados pede confirmação e volta ao vazio', (
    tester,
  ) async {
    final repository = await openProfile(tester, stored: _ana);
    await tapText(tester, 'Editar');
    await tapText(tester, 'Apagar meus dados');
    expect(find.text('Apagar seus dados?'), findsOneWidget);
    expect(repository.writes, 0);
    await tester.tap(find.text('Apagar'));
    await tester.pumpAndSettle();

    expect(repository.stored, Profile.empty);
    expect(find.text('Seu contato em um código'), findsOneWidget);
    expect(find.text('Ana Lima'), findsNothing);
  });

  testWidgets('"Manter" ou tocar fora não apaga', (tester) async {
    final repository = await openProfile(tester, stored: _ana);
    await tapText(tester, 'Editar');

    await tapText(tester, 'Apagar meus dados');
    await tester.tap(find.text('Manter'));
    await tester.pumpAndSettle();
    expect(find.text('Apagar seus dados?'), findsNothing);

    await tapText(tester, 'Apagar meus dados');
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(find.text('Apagar seus dados?'), findsNothing);
    expect(find.text('Meu contato'), findsOneWidget);
    expect(repository.writes, 0);
    expect(repository.stored, _ana);
  });

  testWidgets('falha ao salvar ou apagar avisa e fica na tela', (tester) async {
    final repository = await openProfile(tester, stored: _ana);
    await tapText(tester, 'Editar');
    repository.broken = true;

    await tapText(tester, 'Salvar');
    expect(find.textContaining('Nada foi gravado'), findsOneWidget);
    await deleteData(tester);
    expect(find.textContaining('Não deu para apagar'), findsOneWidget);
    expect(find.text('Meu contato'), findsOneWidget);
    expect(repository.stored, _ana);
  });

  testWidgets('sem acesso aos dados, avisa e não deixa editar', (tester) async {
    final repository = FakeProfileRepository(_ana)..broken = true;
    await openProfile(tester, repository: repository);

    expect(find.textContaining('Não deu para abrir'), findsOneWidget);
    expect(find.text('Preencher contato'), findsNothing);
    expect(find.text('Editar'), findsNothing);
    expect(find.text('Tema'), findsOneWidget);

    repository.broken = false;
    await tapText(tester, 'Tentar de novo');
    expect(find.text('Ana Lima'), findsOneWidget);
  });

  testWidgets('gravando, "Salvar" não repete e voltar não fecha outra tela', (
    tester,
  ) async {
    final repository = await openProfile(tester, stored: _ana);
    await tapText(tester, 'Editar');
    repository.gate = Completer<void>();
    await tester.tap(find.text('Salvar'));
    await tester.pump();
    await tester.tap(find.text('Salvar'));
    await tester.tap(find.bySemanticsLabel('Voltar'));
    await tester.pumpAndSettle();
    repository.gate!.complete();
    await tester.pumpAndSettle();

    expect(repository.writes, 1);
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  /// "Meu contato" com um rascunho não salvo e o painel de apagar aberto.
  Future<FakeProfileRepository> openSheetOverDraft(
    WidgetTester tester, {
    Size size = const Size(390, 844),
  }) async {
    final repository = await openProfile(tester, stored: _ana, size: size);
    await tapText(tester, 'Editar');
    await tester.enterText(field('Nome'), 'Rascunho');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tapText(tester, 'Apagar meus dados');
    return repository;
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
      testWidgets('toque duplo em "Manter" não toca na edição ($name)', (
        tester,
      ) async {
        final repository = await openSheetOverDraft(tester, size: size);

        await tapTwice(tester, tester.getCenter(find.text('Manter')), gap);

        expect(repository.writes, 0);
        expect(find.text('Meu contato'), findsOneWidget);
        expect(find.text('Rascunho'), findsOneWidget);
      });

      testWidgets('toque duplo em "Apagar" só apaga ($name)', (tester) async {
        final repository = await openSheetOverDraft(tester, size: size);

        await tapTwice(tester, tester.getCenter(find.text('Apagar')), gap);

        expect(repository.writes, 1);
        expect(repository.stored, Profile.empty);
        expect(find.text('Seu contato em um código'), findsOneWidget);
      });
    }
  }

  testWidgets('toque duplo fora do painel não volta nem descarta', (
    tester,
  ) async {
    final repository = await openSheetOverDraft(tester);
    // O painel cobre a tela: o ponto de "Voltar" fica no escurecido.
    final back = tester.getCenter(
      find.bySemanticsLabel('Voltar', skipOffstage: false),
    );

    await tapTwice(tester, back, 40);

    expect(find.text('Meu contato'), findsOneWidget);
    expect(find.text('Rascunho'), findsOneWidget);
    expect(repository.writes, 0);
  });

  testWidgets('depois de fechar o painel, a edição volta a responder', (
    tester,
  ) async {
    final repository = await openSheetOverDraft(tester);
    await tester.tap(find.text('Manter'));
    await tester.pumpAndSettle();

    await tapText(tester, 'Salvar');

    expect(repository.stored.name, 'Rascunho');
  });

  for (final (from, to) in [
    (Brightness.light, Brightness.dark),
    (Brightness.dark, Brightness.light),
  ]) {
    testWidgets('o painel aberto acompanha o tema, de ${from.name}', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = from;
      final repository = FakeProfileRepository(_ana);
      useScreen(tester, brightness: from);
      await pumpApp(tester, profile: repository);
      await tester.tap(tab('Perfil'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Editar');
      await tapText(tester, 'Apagar meus dados');

      tester.platformDispatcher.platformBrightnessTestValue = to;
      await tester.pumpAndSettle();

      final colors = to == Brightness.dark ? AppColors.dark : AppColors.light;
      final panel = tester.widget<Material>(
        find
            .ancestor(
              of: find.text('Apagar seus dados?'),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(panel.color, colors.background);
      await expectLater(tester, meetsGuideline(appliedContrast));
    });
  }

  for (final (action, message) in [
    ('Salvar', 'Nada foi gravado'),
    ('Apagar', 'Não deu para apagar'),
  ]) {
    testWidgets('a tela rola até o aviso de falha ($action)', (tester) async {
      final repository = await openProfile(
        tester,
        stored: _ana,
        size: const Size(320, 568),
        textScale: 2,
      );
      await tapText(tester, 'Editar');
      repository.broken = true;
      if (action == 'Apagar') await tapText(tester, 'Apagar meus dados');

      await tester.tap(find.text(action));
      await tester.pumpAndSettle();

      final view = tester.getRect(find.byType(SingleChildScrollView).last);
      final notice = tester.getRect(find.textContaining(message));
      expect(notice.top, greaterThanOrEqualTo(view.top));
      expect(notice.bottom, lessThanOrEqualTo(view.bottom));
    });
  }

  testWidgets('a tela rola até o campo com erro', (tester) async {
    await openProfile(tester, size: const Size(320, 568), textScale: 2);
    await tapText(tester, 'Preencher contato');
    await tester.enterText(find.byType(TextField).at(1), 'abc');
    // Com o teclado aberto, "Salvar" fica no fim do conteúdo, longe do campo.
    tester.view.viewInsets = const FakeViewPadding(bottom: 216);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Salvar'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    final view = tester.getRect(find.byType(SingleChildScrollView).last);
    final phone = tester.getRect(find.byType(TextField).at(1));
    expect(phone.top, greaterThanOrEqualTo(view.top));
    expect(phone.bottom, lessThanOrEqualTo(view.bottom));
  });

  testWidgets('gravando, "Salvar" fica desligado', (tester) async {
    final repository = await openProfile(tester, stored: _ana);
    await tapText(tester, 'Editar');
    repository.gate = Completer<void>();
    await tester.tap(find.text('Salvar'));
    await tester.pump();

    final button = tester.widget<PrimaryButton>(find.byType(PrimaryButton));
    expect(button.onPressed, isNull);
    repository.gate!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('gravar com outra tela por cima não a fecha', (tester) async {
    final repository = await openProfile(tester, stored: _ana);
    await tapText(tester, 'Editar');
    repository.gate = Completer<void>();
    await tester.tap(find.text('Salvar'));
    await tester.pump();
    unawaited(
      Navigator.of(tester.element(find.text('Salvar'))).push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('por cima')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    repository.gate!.complete();
    await tester.pumpAndSettle();

    expect(find.text('por cima'), findsOneWidget);
  });

  testWidgets('cada tema tem a sua amostra de cor', (tester) async {
    await openProfile(tester);

    final swatches = [
      for (final box in tester.widgetList<Container>(
        find.descendant(
          of: find.byType(ChoiceGroup),
          matching: find.byType(Container),
        ),
      ))
        if (box.decoration case final BoxDecoration d
            when d.shape == BoxShape.circle)
          (d.color, (d.gradient as LinearGradient?)?.colors),
    ];
    final white = AppColors.light.background;
    final black = AppColors.dark.background;
    expect(swatches, hasLength(3));
    expect(swatches[0].$2, [white, white, black, black]);
    expect(swatches[1], (white, null));
    expect(swatches[2], (black, null));
  });

  testWidgets('sem módulo que aceite contato, não há "Criar meu QR Code"', (
    tester,
  ) async {
    await openProfile(tester, stored: _ana, modules: const [FakeToolModule()]);

    expect(find.text('Criar meu QR Code'), findsNothing);
  });

  testWidgets('"Criar meu QR Code" leva o contato em memória', (tester) async {
    Object? extra;
    late Uri uri;
    final module = FakeToolModule(
      contactPath: '/fake/contato',
      customRoutes: [
        GoRoute(
          path: '/fake',
          builder: (context, state) => const Scaffold(),
          routes: [
            GoRoute(
              path: 'contato',
              builder: (context, state) {
                extra = state.extra;
                uri = state.uri;
                return const Scaffold(body: Text('formulário'));
              },
            ),
          ],
        ),
      ],
    );
    const full = Profile(
      name: 'Ana Lima',
      phone: '+55 11 5550-1234',
      email: 'ana@exemplo.com',
    );
    await openProfile(tester, stored: full, modules: [module]);

    await tapText(tester, 'Criar meu QR Code');

    expect(find.text('formulário'), findsOneWidget);
    final contact = extra! as ContactData;
    expect(
      (contact.name, contact.phone, contact.email),
      (full.name, full.phone, full.email),
    );
    expect(uri.toString(), '/fake/contato');
  });

  testWidgets('o tema vale na hora e fica guardado', (tester) async {
    final theme = FakeThemePreference();
    await openProfile(tester, theme: theme);
    Color background() =>
        Theme.of(tester.element(find.byType(ProfileScreen)))
            .scaffoldBackgroundColor;
    expect(background(), AppColors.light.background);

    await tester.tap(find.text('Preto'));
    await tester.pump();

    expect(background(), AppColors.dark.background);
    expect(theme.stored, ThemeChoice.dark);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.tap(find.text('Branco'));
    await tester.pump();
    expect(background(), AppColors.light.background);

    await tester.tap(find.text('Sistema'));
    await tester.pumpAndSettle();
    expect(background(), AppColors.dark.background);
  });

  testWidgets('o tema escolhido e depois desfeito vale ao reabrir', (
    tester,
  ) async {
    final theme = FakeThemePreference();
    Future<ThemeMode?> reopen() async {
      await tester.pumpWidget(const SizedBox());
      await pumpApp(tester, theme: theme);
      return tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode;
    }

    await openProfile(tester, theme: theme);
    await tapText(tester, 'Preto');
    expect(await reopen(), ThemeMode.dark);

    await tester.tap(tab('Perfil'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Sistema');
    expect(await reopen(), ThemeMode.system);
  });

  testWidgets('a primeira tela já sai no tema guardado', (tester) async {
    useScreen(tester);
    await pumpApp(tester, theme: FakeThemePreference(ThemeChoice.dark));

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
  });

  testWidgets('tema que não dá para guardar vale e avisa', (tester) async {
    final theme = FakeThemePreference()..broken = true;
    await openProfile(tester, theme: theme);

    await tapText(tester, 'Preto');

    expect(find.textContaining('Não deu para guardar o tema'), findsOneWidget);
  });

  testWidgets('Sobre: versão, licença, licenças e privacidade', (tester) async {
    await openProfile(tester);
    await tester.scrollUntilVisible(
      find.text('Privacidade'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('1.0.0'), findsOneWidget);
    expect(find.text('Apache 2.0'), findsOneWidget);
    expect(find.text('Histórico'), findsOneWidget); // só o item da barra

    await tapText(tester, 'Privacidade');
    expect(find.byType(GlassBar), findsNothing);
    expect(find.text('O Open Tool não coleta nada'), findsOneWidget);
    expect(find.textContaining('pede ao iPhone'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Voltar'));
    await tester.pumpAndSettle();

    await tapText(tester, 'Licenças de terceiros');
    expect(find.byType(LicensePage), findsOneWidget);
    expect(find.byType(GlassBar), findsNothing);
  });

  testWidgets('a seção do histórico só aparece se alguém a preencher', (
    tester,
  ) async {
    await openProfile(tester);
    final context = tester.element(find.byType(ProfileScreen));

    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ProfileScreen(
            historySection: (_) => const Text('seção do módulo'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('seção do módulo'), findsOneWidget);
  });

  for (final theme in [ThemeChoice.light, ThemeChoice.dark]) {
    testWidgets('contraste no tema ${theme.name}', (tester) async {
      await openProfile(
        tester,
        stored: _ana,
        modules: const [FakeToolModule(contactPath: '/fake')],
        theme: FakeThemePreference(theme),
      );
      await expectLater(tester, meetsGuideline(appliedContrast));

      await tapText(tester, 'Editar');
      await expectLater(tester, meetsGuideline(appliedContrast));
      await tapText(tester, 'Apagar meus dados');
      await expectLater(tester, meetsGuideline(appliedContrast));
      await tester.tap(find.text('Manter'));
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('Voltar'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Privacidade');
      await expectLater(tester, meetsGuideline(appliedContrast));
    });
  }

  for (final (size, scale) in [
    (const Size(320, 568), 2.0),
    (const Size(375, 812), 1.3),
  ]) {
    testWidgets('cabe em ${size.width.toInt()} com fonte ${scale}x', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await openProfile(
        tester,
        stored: const Profile(
          name: 'Ana Maria de Albuquerque Lima',
          phone: '+55 11 5550-1234',
          email: 'anamariadealbuquerquelima@exemplodedominio.com.br',
        ),
        modules: const [FakeToolModule(contactPath: '/fake')],
        size: size,
        textScale: scale,
      );
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      await tapText(tester, 'Editar');
      await tapText(tester, 'Apagar meus dados');
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await tester.ensureVisible(find.text('Apagar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apagar'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Privacidade');
      await tester.drag(find.byType(ListView).last, const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      handle.dispose();
    });
  }
}
