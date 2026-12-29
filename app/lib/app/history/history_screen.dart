import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../widgets/empty_state.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key, this.moduleHistory});

  final WidgetBuilder? moduleHistory;

  @override
  Widget build(BuildContext context) {
    final history = moduleHistory;
    if (history != null) return Builder(builder: history);
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabHistory)),
      body: EmptyState(message: l10n.historyEmpty),
    );
  }
}
