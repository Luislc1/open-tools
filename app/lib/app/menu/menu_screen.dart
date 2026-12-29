import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../tool_catalog.dart';

class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key, required this.catalog});

  final ToolCatalog catalog;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final modules = catalog.modules;
    final planned = catalog.planned;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.appTitle)),
      body: ListView.builder(
        itemCount: modules.length + planned.length,
        itemBuilder: (context, index) {
          if (index < modules.length) {
            final module = modules[index];
            return ListTile(
              leading: Icon(module.icon),
              title: Text(module.name(context)),
              subtitle: Text(module.category(context)),
              onTap: () => context.push(module.path),
            );
          }
          final tool = planned[index - modules.length];
          return ListTile(
            enabled: false,
            leading: Icon(tool.icon),
            title: Text(tool.name(l10n)),
            subtitle: Text(l10n.comingSoon),
          );
        },
      ),
    );
  }
}
