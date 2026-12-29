import 'package:app/app/module_registry.dart';
import 'package:app/app/composition.dart';
import 'package:app/app/tool_catalog.dart';
import 'package:app/core/module/tool_module.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/fake_tool_module.dart';

GoRoute route(String path) =>
    GoRoute(path: path, builder: (_, _) => const SizedBox());

void main() {
  test('o app real ainda não registra módulos', () {
    final composition = composeApp(databaseFactory: databaseFactoryFfi);

    expect(registeredModules(composition.database), isEmpty);
    expect(composition.catalog.modules, isEmpty);
    expect(composition.catalog.historyBuilder, isNull);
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

  test('os ícones das planejadas seguem a grade do contrato', () {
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
    (
      'ícone com linha a menos',
      [
        const FakeToolModule(icon: ToolIcon(['###########'])),
      ],
    ),
    (
      'ícone com caractere fora da grade',
      [FakeToolModule(icon: ToolIcon(List.filled(11, '#####x#####')))],
    ),
    (
      'ícone com linha curta',
      [FakeToolModule(icon: ToolIcon(List.filled(11, '##########')))],
    ),
  ]) {
    test('recusa $reason', () {
      expect(() => ToolCatalog(modules), throwsArgumentError);
    });
  }
}
