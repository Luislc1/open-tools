import 'package:app/app/menu/favorites_view_model.dart';
import 'package:app/app/menu/menu_screen.dart';
import 'package:app/app/settings/favorites_preference.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/app/tool_catalog.dart';
import 'package:app/core/failure.dart';
import 'package:app/core/module/tool_module.dart';
import 'package:app/core/result.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/shared/widgets/line_icon.dart';
import 'package:app/shared/widgets/plate.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_tool_module.dart';
import '../support/pump_app.dart';

class _Favorites implements FavoritesPreference {
  _Favorites([this.saved = const []]);

  List<String> saved;
  var broken = false;

  /// Quantas leituras ainda falham.
  var failingLoads = 0;

  @override
  Future<Result<List<String>>> load() async {
    if (broken || failingLoads-- > 0) return const Err(StorageFailure());
    return Ok(saved);
  }

  @override
  Future<Result<void>> save(List<String> ids) async {
    if (broken) return const Err(StorageFailure());
    saved = ids;
    return const Ok(null);
  }
}

const _notSaved =
    'Não deu para guardar os favoritos. Eles voltam ao anterior quando o app '
    'reabrir.';

final _qr = FakeToolModule(
  id: 'qr',
  title: 'QR Code',
  shortcuts: [
    ToolShortcut(path: '/qr', label: (_) => 'Link', icon: LineIcons.link),
  ],
);
const _pdf = FakeToolModule(id: 'pdf', title: 'PDF');
const _other = FakeToolModule(id: 'text', title: 'Textos');

Future<void> _pump(
  WidgetTester tester,
  FavoritesPreference favorites, {
  List<ToolModule>? modules,
  Brightness brightness = Brightness.light,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      // Uma árvore nova a cada chamada, como ao reabrir o app.
      key: UniqueKey(),
      theme: buildAppTheme(brightness),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: const [Locale('pt', 'BR')],
      locale: const Locale('pt', 'BR'),
      home: MenuScreen(
        catalog: ToolCatalog(modules ?? [_qr, _pdf, _other]),
        favorites: favorites,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

double _top(WidgetTester tester, String name) =>
    tester.getTopLeft(find.text(name)).dy;

List<String> _order(WidgetTester tester) =>
    ['QR Code', 'PDF', 'Textos']
      ..sort((a, b) => _top(tester, a).compareTo(_top(tester, b)));

Finder _star(String name) => find.bySemanticsLabel('Favoritar $name');

List<String> _announcements(WidgetTester tester) {
  final messages = <String>[];
  tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(
    SystemChannels.accessibility,
    (message) async {
      if (message case {'type': 'announce', 'data': final Map data}) {
        messages.add(data['message'] as String);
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
  return messages;
}

void main() {
  setUpAll(loadAppFont);

  group('FavoritesViewModel', () {
    const modules = [FakeToolModule(id: 'a'), FakeToolModule(id: 'b'), _pdf];
    List<String> ids(FavoritesViewModel model) => [
      for (final module in model.ordered(modules)) module.id,
    ];

    test('favoritas no topo, na ordem em que foram marcadas', () async {
      final stored = _Favorites();
      final model = FavoritesViewModel(stored);

      expect(await model.toggle('pdf'), isTrue);
      expect(await model.toggle('b'), isTrue);
      expect(ids(model), ['pdf', 'b', 'a']);
      expect(stored.saved, ['pdf', 'b']);

      expect(await model.toggle('pdf'), isFalse);
      expect(ids(model), ['b', 'a', 'pdf']);
      expect(stored.saved, ['b']);
    });

    test('um id sem módulo é ignorado, e um repetido conta uma vez', () async {
      final model = FavoritesViewModel(_Favorites(['sumiu', 'b', 'b']));
      await model.load();

      expect(ids(model), ['b', 'a', 'pdf']);
    });

    test('marcar antes de a leitura terminar não apaga o guardado', () async {
      final stored = _Favorites(['b']);
      final model = FavoritesViewModel(stored);

      await model.toggle('pdf');

      expect(stored.saved, ['b', 'pdf']);
    });

    test('uma falha de leitura não fica guardada', () async {
      final stored = _Favorites(['b'])..failingLoads = 1;
      final model = FavoritesViewModel(stored);
      await model.load();
      expect(model.isFavorite('b'), isFalse);

      await model.toggle('pdf');

      expect(stored.saved, ['b', 'pdf']);
      expect(model.saveFailed, isFalse);
    });

    test('marcar ou desmarcar segue o que a pessoa via ao tocar', () async {
      final stored = _Favorites(['pdf', 'b'])..failingLoads = 1;
      final model = FavoritesViewModel(stored);
      await model.load();
      // Na tela, "pdf" está desmarcada, embora esteja guardada.
      expect(model.isFavorite('pdf'), isFalse);

      expect(await model.toggle('pdf'), isTrue);

      expect(model.isFavorite('pdf'), isTrue);
      expect(stored.saved, ['b', 'pdf']);
    });

    test('sem conseguir ler, não grava por cima do guardado', () async {
      final stored = _Favorites(['b'])..failingLoads = 2;
      final model = FavoritesViewModel(stored);
      await model.load();

      await model.toggle('pdf');

      expect(stored.saved, ['b']);
      expect(model.isFavorite('pdf'), isTrue);
      expect(model.saveFailed, isTrue);
    });

    test('sem gravar, a escolha vale na tela e a falha aparece', () async {
      final stored = _Favorites();
      final model = FavoritesViewModel(stored);
      await model.load();
      stored.broken = true;

      await model.toggle('pdf');
      expect(model.isFavorite('pdf'), isTrue);
      expect(model.saveFailed, isTrue);

      stored.broken = false;
      await model.toggle('b');
      expect(model.saveFailed, isFalse);
    });

    test('depois do dispose, não avisa ninguém', () async {
      final model = FavoritesViewModel(_Favorites(['b']));
      final loading = model.load();
      model.dispose();

      await expectLater(loading, completes);
    });
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'a estrela leva ao topo, anuncia e desfaz (${brightness.name})',
      (tester) async {
        final handle = tester.ensureSemantics();
        final spoken = _announcements(tester);
        final stored = _Favorites();
        useScreen(tester, size: const Size(390, 1400), brightness: brightness);
        await _pump(tester, stored, brightness: brightness);

        expect(_order(tester), ['QR Code', 'PDF', 'Textos']);
        expect(
          tester.getSemantics(_star('PDF')),
          isSemantics(isButton: true, isSelected: false, hasTapAction: true),
        );

        await tester.tap(_star('PDF'));
        await tester.pumpAndSettle();
        // Não abriu a ferramenta.
        expect(find.byType(Plate), findsNWidgets(3));
        expect(_order(tester), ['PDF', 'QR Code', 'Textos']);
        expect(stored.saved, ['pdf']);
        expect(
          tester.getSemantics(_star('PDF')),
          isSemantics(isSelected: true),
        );
        expect(spoken.last, 'PDF nos favoritos, no topo do menu');
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

        await tester.tap(_star('PDF'));
        await tester.pumpAndSettle();
        expect(_order(tester), ['QR Code', 'PDF', 'Textos']);
        expect(stored.saved, isEmpty);
        expect(spoken.last, 'PDF fora dos favoritos');
        handle.dispose();
      },
    );
  }

  testWidgets('a placa também oferece a ação, com e sem atalhos', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final stored = _Favorites();
    useScreen(tester, size: const Size(390, 1400));
    await _pump(tester, stored);

    Future<void> act(String text, String label) async {
      final node = tester.getSemantics(find.text(text));
      final action = CustomSemanticsAction(label: label);
      expect(node, isSemantics(customActions: [action]));
      tester.binding.renderViews.first.owner!.semanticsOwner!.performAction(
        node.id,
        SemanticsAction.customAction,
        CustomSemanticsAction.getIdentifier(action),
      );
      await tester.pumpAndSettle();
    }

    await act('PDF', 'Favoritar PDF');
    await act('QR Code', 'Favoritar QR Code');
    expect(stored.saved, ['pdf', 'qr']);
    await act('PDF', 'Tirar PDF dos favoritos');
    expect(stored.saved, ['qr']);
    handle.dispose();
  });

  testWidgets('a escolha permanece ao reabrir, e o id sumido não atrapalha', (
    tester,
  ) async {
    useScreen(tester, size: const Size(390, 1400));
    final stored = _Favorites(['sumiu', 'text', 'pdf']);
    await _pump(tester, stored);

    expect(_order(tester), ['Textos', 'PDF', 'QR Code']);
    await _pump(tester, stored);
    expect(_order(tester), ['Textos', 'PDF', 'QR Code']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('com uma ferramenta só não há estrela', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, _Favorites(['qr']), modules: [_qr]);

    expect(_star('QR Code'), findsNothing);
    expect(find.byType(Plate), findsOneWidget);
    handle.dispose();
  });

  for (final reduced in [false, true]) {
    testWidgets('sem poder gravar, a tela rola até o aviso e o anuncia'
        '${reduced ? ' sem animar' : ''}', (tester) async {
      final handle = tester.ensureSemantics();
      final spoken = _announcements(tester);
      useScreen(tester, size: const Size(320, 568), textScale: 2);
      if (reduced) {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(reduceMotion: true);
      }
      final stored = _Favorites();
      await _pump(tester, stored);
      stored.broken = true;
      expect(find.text(_notSaved), findsNothing);
      await tester.scrollUntilVisible(_star('Textos'), 100);
      await tester.pumpAndSettle();

      await tester.tap(_star('Textos'));
      if (reduced) {
        // Só quadros, sem passar o tempo: uma animação não teria saído do
        // lugar.
        await tester.pump();
        await tester.pump();
      } else {
        await tester.pumpAndSettle();
      }

      final notice = tester.getRect(find.text(_notSaved));
      expect(notice.top, greaterThanOrEqualTo(47));
      expect(notice.bottom, lessThanOrEqualTo(568 - 34));
      expect(
        spoken.single,
        'Textos nos favoritos, no topo do menu. $_notSaved',
      );
      expect(tester.takeException(), isNull);
      handle.dispose();
    });
  }

  testWidgets('o nome do app é só o nome do app', (tester) async {
    final handle = tester.ensureSemantics();
    useScreen(tester, size: const Size(390, 1400));
    await _pump(tester, _Favorites(), modules: [_qr, _pdf]);

    final node = tester.getSemantics(find.text('Open Tool'));
    expect(node.rect.height, lessThan(100));
    handle.dispose();
  });

  testWidgets('cada placa lê a sua descrição', (tester) async {
    final handle = tester.ensureSemantics();
    useScreen(tester, size: const Size(390, 1400));
    await _pump(
      tester,
      _Favorites(),
      modules: [
        for (final id in ['qr', 'pdf'])
          FakeToolModule(
            id: id,
            title: id.toUpperCase(),
            summary: 'Descrição de $id',
            shortcuts: [
              ToolShortcut(
                path: '/$id',
                label: (_) => 'Abrir $id',
                icon: LineIcons.link,
              ),
            ],
          ),
      ],
    );

    expect(find.semantics.byLabel('Descrição de qr'), findsOne);
    expect(find.semantics.byLabel('Descrição de pdf'), findsOne);
    handle.dispose();
  });

  testWidgets('marcada, a estrela fica cheia', (tester) async {
    final handle = tester.ensureSemantics();
    useScreen(tester, size: const Size(390, 1400));
    await _pump(tester, _Favorites(), modules: [_qr, _pdf]);
    bool filled(String name) {
      // A estrela é o último ícone da pilha que junta a placa e ela.
      final plate = find
          .ancestor(of: find.text(name), matching: find.byType(Stack))
          .first;
      final icon = tester.widget<LineIcon>(
        find.descendant(of: plate, matching: find.byType(LineIcon)).last,
      );
      return (icon.icon.parts.single as IconPath).filled;
    }

    expect(filled('PDF'), isFalse);
    expect(filled('QR Code'), isFalse);

    await tester.tap(_star('PDF'));
    await tester.pumpAndSettle();

    expect(filled('PDF'), isTrue);
    expect(filled('QR Code'), isFalse);
    handle.dispose();
  });

  testWidgets('cabendo, o nome fica ao lado da estrela', (tester) async {
    final handle = tester.ensureSemantics();
    useScreen(tester);
    await _pump(tester, _Favorites(), modules: [_qr, _pdf]);

    for (final name in ['QR Code', 'PDF']) {
      final star = tester.getRect(_star(name));
      final title = tester.getRect(find.text(name));
      expect(title.top, lessThan(star.bottom));
      expect(title.right, lessThanOrEqualTo(star.left));
    }
    handle.dispose();
  });

  testWidgets('tocar de novo no meio do deslize volta de onde está', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    useScreen(tester, size: const Size(390, 1400));
    await _pump(tester, _Favorites());
    final start = _top(tester, 'PDF');

    await tester.tap(_star('PDF'));
    await tester.pump();
    // Cedo, antes de as duas placas se cruzarem e uma cobrir a outra.
    await tester.pump(const Duration(milliseconds: 20));
    final middle = _top(tester, 'PDF');
    expect(middle, lessThan(start));

    await tester.tap(_star('PDF'));
    await tester.pump();
    // Sem salto: parte do ponto em que estava.
    expect(_top(tester, 'PDF'), moreOrLessEquals(middle, epsilon: 0.5));
    await tester.pumpAndSettle();
    expect(_top(tester, 'PDF'), moreOrLessEquals(start));
    handle.dispose();
  });

  testWidgets('a placa desliza até o lugar novo em 220 ms', (tester) async {
    final handle = tester.ensureSemantics();
    useScreen(tester, size: const Size(390, 1400));
    await _pump(tester, _Favorites());
    final before = _top(tester, 'PDF');

    await tester.tap(_star('PDF'));
    await tester.pump();
    await tester.pump();
    // O primeiro quadro ainda está no lugar antigo.
    expect(_top(tester, 'PDF'), moreOrLessEquals(before));
    await tester.pump(const Duration(milliseconds: 100));
    final middle = _top(tester, 'PDF');
    await tester.pump(const Duration(milliseconds: 130));
    final after = _top(tester, 'PDF');

    expect(middle, lessThan(before));
    expect(middle, greaterThan(after));
    expect(tester.hasRunningAnimations, isFalse);
    handle.dispose();
  });

  testWidgets('com Reduzir Movimento, troca direto', (tester) async {
    final handle = tester.ensureSemantics();
    useScreen(tester, size: const Size(390, 1400));
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(reduceMotion: true);
    await _pump(tester, _Favorites());
    final first = _top(tester, 'QR Code');

    await tester.tap(_star('PDF'));
    await tester.pump();
    await tester.pump();

    expect(_top(tester, 'PDF'), moreOrLessEquals(first));
    await tester.pumpAndSettle();
    handle.dispose();
  });

  for (final (width, scale) in [(320.0, 1.0), (320.0, 2.0), (390.0, 2.0)]) {
    testWidgets('a estrela não cobre o texto em $width x$scale', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      useScreen(tester, size: Size(width, 3000), textScale: scale);
      await _pump(
        tester,
        _Favorites(),
        modules: const [
          _pdf,
          FakeToolModule(id: 'calc', title: 'Calculadoras'),
        ],
      );

      for (final name in ['PDF', 'Calculadoras']) {
        final star = tester.getRect(_star(name));
        // "Calculadoras" também está em "Em breve".
        final title = find.descendant(
          of: find.byType(Plate),
          matching: find.text(name),
        );
        expect(star.overlaps(tester.getRect(title)), isFalse);
      }
      expect(tester.takeException(), isNull);
      handle.dispose();
    });
  }
}
