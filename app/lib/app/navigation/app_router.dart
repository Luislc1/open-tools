import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../history/history_screen.dart';
import '../menu/menu_screen.dart';
import '../profile/profile_screen.dart';
import '../tool_catalog.dart';
import '../widgets/empty_state.dart';
import 'tabs_shell.dart';

abstract final class AppPaths {
  static const menu = '/';
  static const history = '/history';
  static const profile = '/profile';
}

GoRouter buildAppRouter(ToolCatalog catalog) {
  return GoRouter(
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => TabsShell(shell: shell),
        branches: [
          _tab(
            AppPaths.menu,
            (context) => MenuScreen(catalog: context.read<ToolCatalog>()),
          ),
          _tab(
            AppPaths.history,
            (context) => HistoryScreen(
              moduleHistory: context.read<ToolCatalog>().historyBuilder,
            ),
          ),
          _tab(AppPaths.profile, (context) => const ProfileScreen()),
        ],
      ),
      // Fora das abas: cobrem a barra.
      for (final module in catalog.modules) ...module.routes,
    ],
    errorBuilder: (context, state) {
      final l10n = AppLocalizations.of(context);
      return Scaffold(
        body: EmptyState(
          message: l10n.pageNotFound,
          action: TextButton(
            onPressed: () => context.go(AppPaths.menu),
            child: Text(l10n.backToMenu),
          ),
        ),
      );
    },
  );
}

StatefulShellBranch _tab(String path, WidgetBuilder builder) {
  return StatefulShellBranch(
    routes: [
      GoRoute(path: path, builder: (context, state) => builder(context)),
    ],
  );
}
