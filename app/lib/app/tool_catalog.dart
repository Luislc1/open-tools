import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../core/module/tool_module.dart';
import 'app_migrations.dart';
import 'menu/planned_tools.dart';

/// Os módulos registrados e as ferramentas que ainda faltam.
class ToolCatalog {
  /// Lança [ArgumentError] se um módulo quebrar o contrato.
  ToolCatalog(List<ToolModule> modules) : modules = List.unmodifiable(modules) {
    _validate();
  }

  static final _validId = RegExp(r'^[a-z][a-z0-9_]*$');
  static const _reservedIds = {appMigrationOwner, 'history', 'profile'};

  final List<ToolModule> modules;

  /// Planejadas que nenhum módulo registrado substituiu.
  late final List<PlannedTool> planned = List.unmodifiable(
    plannedTools.where((tool) => modules.every((m) => m.id != tool.id)),
  );

  /// Enquanto só um módulo tiver histórico, a aba mostra o dele.
  WidgetBuilder? get historyBuilder {
    for (final module in modules) {
      final builder = module.historyBuilder;
      if (builder != null) return builder;
    }
    return null;
  }

  void _validate() {
    final ids = <String>{};
    for (final module in modules) {
      final id = module.id;
      if (!_validId.hasMatch(id) || _reservedIds.contains(id)) {
        throw ArgumentError.value(id, 'id', 'Identificador inválido');
      }
      if (!ids.add(id)) {
        throw ArgumentError.value(id, 'id', 'Identificador repetido');
      }
      if (!_isValidGrid(module.icon.rows)) {
        throw ArgumentError.value(
          module.icon.rows,
          'icon',
          'O ícone de "$id" deve ter ${ToolIcon.size} linhas de '
              '${ToolIcon.size} caracteres "#" ou "."',
        );
      }
      final paths = _topPaths(module.routes).toList();
      if (!paths.contains(module.path) ||
          paths.any(
            (p) => p != module.path && !p.startsWith('${module.path}/'),
          )) {
        throw ArgumentError.value(
          paths,
          'routes',
          'As rotas de "$id" devem incluir ${module.path} e ficar sob ela',
        );
      }
    }
  }

  static final _gridRow = RegExp('^[#.]{${ToolIcon.size}}\$');

  static bool _isValidGrid(List<String> rows) =>
      rows.length == ToolIcon.size && rows.every(_gridRow.hasMatch);

  static Iterable<String> _topPaths(List<RouteBase> routes) sync* {
    for (final route in routes) {
      if (route is GoRoute) {
        yield route.path;
      } else {
        yield* _topPaths(route.routes);
      }
    }
  }
}
