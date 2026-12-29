import 'package:app/core/database/migration.dart';
import 'package:app/core/module/tool_module.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Módulo que só existe nos testes.
class FakeToolModule extends ToolModule {
  const FakeToolModule({
    this.id = 'fake',
    this.title = 'Ferramenta de teste',
    this.migrations = const [],
    this.historyBuilder,
    this.customRoutes,
  });

  @override
  final String id;
  final String title;
  final List<RouteBase>? customRoutes;

  @override
  final List<Migration> migrations;

  @override
  final WidgetBuilder? historyBuilder;

  @override
  String name(BuildContext context) => title;

  @override
  String category(BuildContext context) => 'Categoria de teste';

  @override
  IconData get icon => Icons.build;

  @override
  List<RouteBase> get routes =>
      customRoutes ??
      [
        GoRoute(
          path: path,
          builder: (context, state) =>
              Scaffold(appBar: AppBar(), body: Text('Tela de $id')),
        ),
      ];
}
