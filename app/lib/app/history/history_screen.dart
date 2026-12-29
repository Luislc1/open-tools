import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/theme/tokens.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/tab_title.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key, this.moduleHistory, this.onCreateQrCode});

  final WidgetBuilder? moduleHistory;

  /// Sem o módulo de QR Code registrado, o estado vazio não tem ação.
  final VoidCallback? onCreateQrCode;

  @override
  Widget build(BuildContext context) {
    final history = moduleHistory;
    if (history != null) return Builder(builder: history);
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.only(
            top: AppSizes.topTabTitle,
            bottom: MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            TabTitle(l10n.tabHistory),
            EmptyState(
              title: l10n.historyEmptyTitle,
              message: l10n.historyEmptyMessage,
              action: onCreateQrCode == null
                  ? null
                  : PrimaryButton(
                      label: l10n.createQrCode,
                      onPressed: onCreateQrCode,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
