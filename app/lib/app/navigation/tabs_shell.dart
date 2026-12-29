import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/widgets/line_icon.dart';
import 'glass_bar.dart';

/// As três abas e a barra. As telas de ferramenta ficam fora daqui.
class TabsShell extends StatelessWidget {
  const TabsShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final media = MediaQuery.of(context);
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            // As abas recebem a folga da barra como área segura de baixo.
            child: MediaQuery(
              data: media.copyWith(
                padding: media.padding.copyWith(
                  bottom: GlassBar.scrollSlackOf(context),
                ),
              ),
              child: shell,
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: GlassBar(
              selected: shell.currentIndex,
              onSelected: (index) => shell.goBranch(
                index,
                initialLocation: index == shell.currentIndex,
              ),
              items: [
                GlassBarItem(
                  label: l10n.tabMenu,
                  icon: LineIcons.menu,
                  fillsWhenSelected: true,
                ),
                GlassBarItem(label: l10n.tabHistory, icon: LineIcons.history),
                GlassBarItem(
                  label: l10n.tabProfile,
                  icon: LineIcons.profile,
                  fillsWhenSelected: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
