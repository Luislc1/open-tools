import 'package:app/app/composition.dart';
import 'package:app/app/tool_catalog.dart';
import 'package:app/core/module/tool_module.dart';
import 'package:app/features/qr_generator/data/history/history_migrations.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/shared/widgets/line_icon.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/fake_tool_module.dart';

GoRoute route(String path) =>
    GoRoute(path: path, builder: (_, _) => const SizedBox());

ToolShortcut shortcut(String path, {ToolIcon icon = LineIcons.link}) =>
    ToolShortcut(path: path, icon: icon, label: (_) => 'Atalho');

void main() {
  test('aceita atalho na entrada, abaixo dela e com parâmetro', () {
    final module = FakeToolModule(
      shortcuts: [
        shortcut('/fake'),
        shortcut('/fake/a'),
        shortcut('/fake?tipo=b'),
      ],
    );

    expect(ToolCatalog([module]).modules, hasLength(1));
  });

  test('aceita o caminho do contato sob a entrada', () {
    const module = FakeToolModule(contactPath: '/fake/contato');

    expect(ToolCatalog(const [module]).modules, hasLength(1));
  });

  for (final path in ['', 'fake/contato', '/profile', '/fakes']) {
    test('recusa o caminho do contato "$path"', () {
      expect(
        () => ToolCatalog([FakeToolModule(contactPath: path)]),
        throwsArgumentError,
      );
    });
  }

  test('o app real registra o QR Code, que ocupa o lugar planejado', () {
    final catalog = composeApp(databaseFactory: databaseFactoryFfi).catalog;

    final qr = catalog.modules.firstWhere((m) => m.id == 'qr');
    expect(qr.contactPath, '/qr/contact');
    expect(qr.migrations, qrHistoryMigrations);
    expect(qr.shortcuts.map((s) => s.path), [
      '/qr?tipo=wifi',
      '/qr?tipo=link',
      '/qr?tipo=text',
      '/qr?tipo=contact',
    ]);
    expect(catalog.historyBuilder, isNotNull);
    expect(qr.historySectionBuilder, isNotNull);
    expect(catalog.planned.map((t) => t.id), isNot(contains('qr')));
  });

  test('o app real registra o digitalizador no lugar planejado', () {
    final catalog = composeApp(databaseFactory: databaseFactoryFfi).catalog;

    final scanner = catalog.modules.firstWhere((m) => m.id == 'scanner');
    expect(scanner.shortcuts.map((s) => s.path), [
      '/scanner/camera',
      '/scanner/photos',
    ]);
    expect(scanner.routes.whereType<GoRoute>().map((r) => r.path), [
      '/scanner',
      '/scanner/camera',
      '/scanner/photos',
    ]);
    expect(scanner.migrations, isEmpty);
    expect(catalog.planned.map((t) => t.id), isNot(contains('scanner')));
  });

  test('o app real registra o PDF, que ocupa o lugar planejado', () {
    final catalog = composeApp(databaseFactory: databaseFactoryFfi).catalog;

    final pdf = catalog.modules.firstWhere((m) => m.id == 'pdf');
    expect(catalog.modules.map((m) => m.id), ['qr', 'pdf', 'scanner']);
    expect(pdf.shortcuts.map((s) => s.path), [
      '/pdf/merge',
      '/pdf/split',
      '/pdf/organize',
      '/pdf/images',
    ]);
    expect(pdf.migrations, isEmpty);
    expect(pdf.historyBuilder, isNull);
    expect(pdf.contactPath, isNull);
    expect(catalog.planned.map((t) => t.id), isNot(contains('pdf')));
  });

  test('as planejadas são as do menu aprovado, na ordem', () {
    final l10n = lookupAppLocalizations(const Locale('pt'));

    expect(
      [for (final t in ToolCatalog(const []).planned) (t.id, t.name(l10n))],
      const [
        ('qr', 'QR Code'),
        ('pdf', 'PDF'),
        ('scanner', 'Digitalizar'),
        ('image', 'Imagens'),
        ('converter', 'Converter arquivos'),
        ('media', 'Áudio e vídeo'),
        ('text', 'Textos'),
        ('calculator', 'Calculadoras'),
      ],
    );
  });

  test('as planejadas têm ícone aceito pelo contrato', () {
    for (final tool in ToolCatalog(const []).planned) {
      expect(
        () => ToolCatalog([FakeToolModule(icon: tool.icon)]),
        returnsNormally,
        reason: tool.id,
      );
    }
  });

  test('tira da lista planejada só o que foi registrado', () {
    final all = ToolCatalog(const []).planned.map((t) => t.id).toList();
    final catalog = ToolCatalog(const [FakeToolModule(id: 'pdf')]);

    expect(catalog.planned.map((t) => t.id), all.where((id) => id != 'pdf'));
  });

  test('aceita sub-rotas sob a entrada, inclusive dentro de ShellRoute', () {
    final module = FakeToolModule(
      customRoutes: [
        ShellRoute(
          builder: (_, _, child) => child,
          routes: [route('/fake'), route('/fake/detalhe')],
        ),
      ],
    );

    expect(ToolCatalog([module]).modules, hasLength(1));
  });

  for (final (reason, modules) in [
    ('id repetido', [const FakeToolModule(), const FakeToolModule()]),
    ('id de aba', [const FakeToolModule(id: 'history')]),
    ('id reservado ao app', [const FakeToolModule(id: 'app')]),
    ('id com formato inválido', [const FakeToolModule(id: 'Meu PDF')]),
    (
      'sem rota de entrada',
      [
        FakeToolModule(customRoutes: [route('/fake/detalhe')]),
      ],
    ),
    (
      'rota fora do próprio prefixo',
      [
        FakeToolModule(customRoutes: [route('/fake'), route('/profile')]),
      ],
    ),
    ('ícone vazio', [const FakeToolModule(icon: ToolIcon([]))]),
    (
      'atalho com ícone vazio',
      [
        FakeToolModule(
          shortcuts: [shortcut('/fake', icon: const ToolIcon([]))],
        ),
      ],
    ),
    (
      'atalho fora do próprio prefixo',
      [
        FakeToolModule(shortcuts: [shortcut('/profile')]),
      ],
    ),
    (
      'atalho com prefixo parecido',
      [
        FakeToolModule(shortcuts: [shortcut('/fakes')]),
      ],
    ),
  ]) {
    test('recusa $reason', () {
      expect(() => ToolCatalog(modules), throwsArgumentError);
    });
  }
}
