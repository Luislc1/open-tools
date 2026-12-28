import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../database/migration.dart';

/// Uma ferramenta do app. Para incluir uma, implemente este contrato e
/// registre em `app/module_registry.dart`.
///
/// As dependências do módulo (repositórios e afins) chegam pelo construtor.
abstract class ToolModule {
  const ToolModule();

  /// Identificador estável: letras minúsculas, números e `_`. É a base das
  /// rotas, o dono das migrações e o prefixo das tabelas do módulo.
  String get id;

  String name(BuildContext context);

  String category(BuildContext context);

  IconData get icon;

  /// Rota de entrada, aberta pelo menu.
  String get path => '/$id';

  /// Rotas sob [path], abertas por cima das abas. Uma delas é o próprio [path].
  List<RouteBase> get routes;

  List<Migration> get migrations => const [];

  /// Tela completa mostrada na aba Histórico, se o módulo tiver uma.
  WidgetBuilder? get historyBuilder => null;
}
