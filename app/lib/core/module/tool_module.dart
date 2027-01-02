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
    this.title,
    this.semanticLabel,
    this.minWidth,
  });

  /// Rota aberta pelo atalho: o [ToolModule.path] do módulo ou uma abaixo
  /// dele. Pode levar parâmetros, como `?tipo=a`.
  final String path;
  final String Function(BuildContext context) label;
  final ToolIcon icon;

  /// O título da tela que o atalho abre, quando não é "Criar: [label]". Também
  /// é o nome que o leitor de tela diz, se não houver [semanticLabel].
  final String Function(BuildContext context)? title;

  /// O nome que o leitor de tela diz, quando o título não basta para distinguir
  /// o atalho.
  final String Function(BuildContext context)? semanticLabel;

  /// Largura que o atalho pede, em pontos com a fonte em 100%, para o nome
  /// não partir. Quem a informa passa a uma coluna quando nem dois cabem lado
  /// a lado.
  final double? minWidth;
}

/// Um contato entregue a uma ferramenta, em memória: vai no `extra` da rota,
/// nunca no caminho nem na query. Os campos vazios não foram informados.
final class ContactData {
  const ContactData({this.name = '', this.phone = '', this.email = ''});

  final String name;
  final String phone;
  final String email;

  // Sem os valores: nada disso vai para log.
  @override
  String toString() => 'ContactData';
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

  /// A cor da placa e do cabeçalho da ferramenta. Sem valor, a padrão do tema.
  Color? plateColor(BuildContext context) => null;

  /// Rota de entrada, aberta pelo menu.
  String get path => '/$id';

  /// Rota sob [path] que abre um código de contato preenchido com o
  /// [ContactData] recebido em `extra`, ou `null` se a ferramenta não aceita.
  String? get contactPath => null;

  /// Atalhos do menu. Sem eles, a placa inteira abre [path].
  List<ToolShortcut> get shortcuts => const [];

  /// Rotas sob [path], abertas por cima das abas. Uma delas é o próprio [path].
  List<RouteBase> get routes;

  List<Migration> get migrations => const [];

  /// Tela completa mostrada na aba Histórico, se o módulo tiver uma.
  WidgetBuilder? get historyBuilder => null;

  /// A seção do histórico no Perfil, se o módulo guardar um. É parte de uma
  /// lista que rola: não é uma tela.
  WidgetBuilder? get historySectionBuilder => null;

  /// Apaga o que uma execução anterior deixou para trás. O app chama ao abrir,
  /// sem esperar por isto.
  Future<void> cleanUpAtStartup() async {}

  /// O app voltou à frente. Para o que venceu enquanto ele estava suspenso.
  Future<void> onResume() async {}
}
