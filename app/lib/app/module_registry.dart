import '../core/database/app_database.dart';
import '../core/module/tool_module.dart';

/// Monta os módulos, entregando a cada um o que ele precisa.
typedef ModuleRegistry = List<ToolModule> Function(AppDatabase database);

/// Único ponto a alterar para incluir um módulo. A ordem é a do menu.
List<ToolModule> registeredModules(AppDatabase database) => const [];
