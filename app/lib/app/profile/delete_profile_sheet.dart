import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/widgets/confirm_sheet.dart';

/// Pergunta antes de apagar o contato. Fechar sem escolher é manter.
Future<bool> confirmProfileDeletion(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  return confirmDeletion(
    context,
    question: l10n.profileDeleteQuestion,
    detail: l10n.profileDeleteDetail,
    confirmLabel: l10n.profileDeleteConfirm,
    keepLabel: l10n.profileKeep,
  );
}
