import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/theme/tokens.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/primary_button.dart';
import '../history/history_screen.dart';
import '../menu/menu_screen.dart';
import '../profile/privacy_screen.dart';
import '../profile/profile_edit_screen.dart';
import '../profile/profile_screen.dart';
import '../tool_catalog.dart';
import 'plate_route.dart';
import 'tabs_shell.dart';

abstract final class AppPaths {
  static const menu = '/';
  static const history = '/history';
  static const profile = '/profile';
  static const editContact = '/profile/contact';
  static const privacy = '/profile/privacy';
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
          _tab(AppPaths.history, (context) {
            final catalog = context.read<ToolCatalog>();
            final qrCode = catalog.modules.where((m) => m.id == 'qr');
            return HistoryScreen(
              moduleHistory: catalog.historyBuilder,
              onCreateQrCode: qrCode.isEmpty
                  ? null
                  : () => context.push(qrCode.first.path),
            );
          }),
          _tab(AppPaths.profile, (context) => const ProfileScreen()),
        ],
      ),
      // Fora das abas: cobrem a barra.
      GoRoute(
        path: AppPaths.editContact,
        builder: (context, state) => const ProfileEditScreen(),
      ),
      GoRoute(
        path: AppPaths.privacy,
        builder: (context, state) => const PrivacyScreen(),
      ),
      for (final module in catalog.modules)
        ...module.routes.map(withPlateEntry),
    ],
    errorBuilder: (context, state) {
      final l10n = AppLocalizations.of(context);
      return Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: AppSizes.screenMargin),
            child: EmptyState(
              title: l10n.pageNotFound,
              action: PrimaryButton(
                label: l10n.backToMenu,
                onPressed: () => context.go(AppPaths.menu),
              ),
            ),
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
