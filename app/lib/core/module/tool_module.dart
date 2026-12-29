import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../database/migration.dart';

/// Ícone de traço em uma grade de [size] x [size], uma cor só, como os SVGs de
/// `docs/design/icones`.
final class ToolIcon {
  const ToolIcon(this.parts);

  static const size = 24.0;

  final List<IconPart> parts;
}

/// Um elemento do ícone.
sealed class IconPart {
  const IconPart();
}

/// O atributo `d` de um `path` de SVG, com os comandos M, L, H, V, C, S, A e Z.
final class IconPath extends IconPart {
  const IconPath(this.data, {this.filled = false, this.knockout = false});

  final String data;

  /// Sempre preenchido.
  final bool filled;

  /// Com o ícone cheio, é desenhado na cor de trás, para continuar visível.
  final bool knockout;
}

final class IconCircle extends IconPart {
  const IconCircle(this.x, this.y, this.radius, {this.filled = false});

  final double x;
  final double y;
  final double radius;

  /// Sempre preenchido.
  final bool filled;
}

final class IconRect extends IconPart {
  const IconRect(this.x, this.y, this.width, this.height, this.radius);

  final double x;
  final double y;
  final double width;
  final double height;
  final double radius;
}

/// Uma ação direta da ferramenta, mostrada na placa do início.
final class ToolShortcut {
  const ToolShortcut({
    required this.path,
    required this.label,
    required this.icon,
  });

  /// Rota aberta pelo atalho: o [ToolModule.path] do módulo ou uma abaixo
  /// dele. Pode levar parâmetros, como `?tipo=a`.
  final String path;
  final String Function(BuildContext context) label;
  final ToolIcon icon;
}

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

  /// Frase curta mostrada no menu, como "Para Wi-Fi, link, texto ou contato".
  String description(BuildContext context);

  ToolIcon get icon;

  /// Rota de entrada, aberta pelo menu.
  String get path => '/$id';

  /// Atalhos do menu. Sem eles, a placa inteira abre [path].
  List<ToolShortcut> get shortcuts => const [];

  /// Rotas sob [path], abertas por cima das abas. Uma delas é o próprio [path].
  List<RouteBase> get routes;

  List<Migration> get migrations => const [];

  /// Tela completa mostrada na aba Histórico, se o módulo tiver uma.
  WidgetBuilder? get historyBuilder => null;
}
