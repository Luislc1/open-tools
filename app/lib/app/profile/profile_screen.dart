import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../widgets/empty_state.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabProfile)),
      body: EmptyState(message: l10n.profileEmpty),
    );
  }
}
