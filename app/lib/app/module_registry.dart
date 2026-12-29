import '../core/database/app_database.dart';
import '../core/module/tool_module.dart';

/// Monta os módulos, entregando a cada um o que ele precisa.
///
/// Um módulo pode chamar `database.open()` ao ser montado: a abertura só lê as
/// migrações depois que o registro termina. Não dá para esperar por ela aqui.
typedef ModuleRegistry = List<ToolModule> Function(AppDatabase database);

/// Único ponto a alterar para incluir um módulo. A ordem é a do menu.
List<ToolModule> registeredModules(AppDatabase database) => const [];
