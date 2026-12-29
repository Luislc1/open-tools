import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/motion.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/confirm_sheet.dart';
import '../../../../shared/widgets/line_icon.dart';
import '../../../../shared/widgets/list_row.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/section_title.dart';
import '../../domain/history_preference.dart';
import '../../domain/history_repository.dart';
import 'history_changes.dart';
import 'history_settings_view_model.dart';

/// A parte "Histórico" do Perfil: guardar ou não, e apagar.
class HistorySection extends StatelessWidget {
  const HistorySection({
    super.key,
    required this.repository,
    required this.preference,
    required this.changes,
  });

  final HistoryRepository repository;
  final HistoryPreference preference;
  final HistoryChanges changes;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => HistorySettingsViewModel(
        repository: repository,
        preference: preference,
        changes: changes,
      ),
      child: const _Section(),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section();

  Future<void> _erase(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final viewModel = context.read<HistorySettingsViewModel>();
    final confirmed = await confirmDeletion(
      context,
      question: l10n.historyEraseQuestion,
      detail: l10n.historyClearDetail,
      confirmLabel: l10n.historyErase,
      keepLabel: l10n.historyKeep,
    );
    if (confirmed) await viewModel.erase();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final viewModel = context.watch<HistorySettingsViewModel>();
    final enabled = viewModel.enabled;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(l10n.historySection),
        if (viewModel.unavailable)
          Notice.error(l10n.historySettingUnavailable, tight: true),
        if (enabled != null)
          MergeSemantics(
            child: Semantics(
              toggled: enabled,
              child: ListRow(
                label: l10n.historyKeepHere,
                trailing: _Switch(enabled),
                onTap: viewModel.toggle,
              ),
            ),
          ),
        if (enabled == false) Notice.neutral(l10n.historyOffKeeps, tight: true),
        ListRow(
          label: l10n.historyErase,
          opens: true,
          onTap: () => _erase(context),
        ),
        switch (viewModel.message) {
          HistorySettingsMessage.toggleFailed => Notice.error(
            l10n.historyToggleFailed,
            tight: true,
          ),
          HistorySettingsMessage.eraseFailed => Notice.error(
            l10n.historyEraseFailed,
            tight: true,
          ),
          HistorySettingsMessage.erased => Notice.good(
            l10n.historyEraseDone,
            tight: true,
            live: true,
          ),
          null => const SizedBox.shrink(),
        },
      ],
    );
  }
}

/// A chave: ligada, cheia com o visto; desligada, só o contorno.
class _Switch extends StatelessWidget {
  const _Switch(this.on);

  final bool on;

  static const _width = 56.0;
  static const _height = 32.0;
  static const _thumb = 24.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ExcludeSemantics(
      child: SizedBox(
        width: _width,
        height: AppSizes.minTouch,
        child: Center(
          child: Container(
            height: _height,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: on ? colors.ink : colors.background,
              border: Border.all(color: colors.ink, width: 2),
              borderRadius: BorderRadius.circular(_height / 2),
            ),
            child: AnimatedAlign(
              duration: reduceMotionOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 150),
              alignment: on ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: _thumb,
                height: _thumb,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: on ? colors.background : colors.ink,
                ),
                child: on
                    ? LineIcon(LineIcons.check, color: colors.ink, size: 16)
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
