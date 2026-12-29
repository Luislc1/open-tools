import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/confirm_sheet.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/secondary_button.dart';
import '../../../../shared/widgets/section_title.dart';
import '../../../../shared/widgets/tab_title.dart';
import '../../domain/history_preference.dart';
import '../../domain/history_repository.dart';
import '../../domain/qr_encoder.dart';
import 'history_changes.dart';
import 'history_groups.dart';
import 'history_item.dart';
import 'history_view_model.dart';
import 'swipe_to_delete.dart';

/// A aba Histórico do QR Code.
class QrHistoryScreen extends StatelessWidget {
  const QrHistoryScreen({
    super.key,
    required this.repository,
    required this.preference,
    required this.encoder,
    required this.changes,
    required this.onCreate,
    required this.onOpen,
    this.now = DateTime.now,
    this.pageSize = 30,
  });

  final HistoryRepository repository;
  final HistoryPreference preference;
  final QrEncoder encoder;
  final HistoryChanges changes;

  /// Toque em "Criar QR Code", no histórico vazio.
  final void Function(BuildContext context) onCreate;

  /// Toque em um item.
  final void Function(BuildContext context, HistoryReopen reopen) onOpen;

  final DateTime Function() now;
  final int pageSize;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => HistoryViewModel(
        repository: repository,
        preference: preference,
        encoder: encoder,
        changes: changes,
        pageSize: pageSize,
      ),
      child: _History(onCreate: onCreate, onOpen: onOpen, now: now),
    );
  }
}

class _History extends StatefulWidget {
  const _History({
    required this.onCreate,
    required this.onOpen,
    required this.now,
  });

  final void Function(BuildContext) onCreate;
  final void Function(BuildContext, HistoryReopen) onOpen;
  final DateTime Function() now;

  @override
  State<_History> createState() => _HistoryState();
}

/// Uma linha da lista: o título de um grupo ou um item.
typedef _Row = ({HistoryGroup? group, HistoryEntry? entry, bool divider});

class _HistoryState extends State<_History> {
  /// Ao voltar em outro dia, os grupos mudam.
  late final _lifecycle = AppLifecycleListener(onResume: () => setState(() {}));

  /// A quantos itens do fim a página seguinte é pedida.
  static const _prefetch = 5;

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _open(HistoryEntry entry) async {
    final reopen = await context.read<HistoryViewModel>().reopen(entry);
    if (reopen != null && mounted) widget.onOpen(context, reopen);
  }

  Future<void> _clear(HistoryLoaded loaded) async {
    final l10n = AppLocalizations.of(context);
    final viewModel = context.read<HistoryViewModel>();
    final confirmed = await confirmDeletion(
      context,
      // Com páginas por vir, o total não é conhecido. Na lista vazia, o que
      // sobrou não se conta.
      question: loaded.hasMore || loaded.entries.isEmpty
          ? l10n.historyClearAllQuestion
          : l10n.historyClearQuestion(loaded.entries.length),
      detail: l10n.historyClearDetail,
      confirmLabel: l10n.historyClearAll,
      keepLabel: l10n.historyKeep,
    );
    if (confirmed) await viewModel.clear();
  }

  List<_Row> _rows(List<HistoryEntry> entries) {
    final now = widget.now();
    final rows = <_Row>[];
    HistoryGroup? current;
    for (final entry in entries) {
      final group = historyGroupOf(entry.createdAt, now);
      final first = group != current;
      if (first) rows.add((group: group, entry: null, divider: false));
      current = group;
      rows.add((group: null, entry: entry, divider: !first));
    }
    return rows;
  }

  String _groupName(HistoryGroup group) {
    final l10n = AppLocalizations.of(context);
    switch (group) {
      case TodayGroup():
        return l10n.historyToday;
      case YesterdayGroup():
        return l10n.historyYesterday;
      case LastDaysGroup():
        return l10n.historyLastDays;
      case MonthGroup(:final month):
        final name = MaterialLocalizations.of(context).formatMonthYear(month);
        return name[0].toUpperCase() + name.substring(1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final viewModel = context.watch<HistoryViewModel>();
    final state = viewModel.state;
    final loaded = state is HistoryLoaded && state.entries.isNotEmpty
        ? state
        : null;
    final rows = loaded == null ? const <_Row>[] : _rows(loaded.entries);
    final error = switch (viewModel.actionError) {
      HistoryActionError.delete => l10n.historyDeleteFailed,
      HistoryActionError.clear => l10n.historyEraseFailed,
      HistoryActionError.enable => l10n.historyToggleFailed,
      null => null,
    };

    final header = <Widget>[
      TabTitle(
        l10n.tabHistory,
        action: loaded == null
            ? null
            : TextButton(
                onPressed: () => _clear(loaded),
                child: Text(l10n.historyClearAll),
              ),
      ),
      if (error != null) Notice.error(error),
      // Sem itens não há "Apagar tudo" no alto, e pode ter sobrado um logo.
      if (state case HistoryLoaded(entries: [])
          when viewModel.actionError == HistoryActionError.clear)
        _Padded(
          SecondaryButton(
            label: l10n.historyRetry,
            onPressed: () => _clear(state),
          ),
        ),
    ];
    final body = switch (state) {
      HistoryLoading() => [const _Loading()],
      HistoryUnavailable() => [
        Notice.error(l10n.historyReadFailed),
        _Padded(
          SecondaryButton(label: l10n.historyRetry, onPressed: viewModel.load),
        ),
      ],
      HistoryLoaded(entries: [], enabled: false) => [
        EmptyState(
          title: l10n.historyOffTitle,
          message: l10n.historyOffMessage,
          action: PrimaryButton(
            label: l10n.historyTurnOn,
            onPressed: viewModel.enable,
          ),
        ),
      ],
      HistoryLoaded(entries: []) => [
        EmptyState(
          title: l10n.historyEmptyTitle,
          message: l10n.historyEmptyMessage,
          action: PrimaryButton(
            label: l10n.createQrCode,
            onPressed: () => widget.onCreate(context),
          ),
        ),
      ],
      HistoryLoaded(enabled: false) => [_OffBanner(onEnable: viewModel.enable)],
      HistoryLoaded() => const <Widget>[],
    };
    final top = [...header, ...body];
    final footer = <Widget>[
      if (loaded != null) ...[
        if (viewModel.moreFailed) ...[
          Notice.error(l10n.historyMoreFailed),
          _Padded(
            SecondaryButton(
              label: l10n.historyRetry,
              onPressed: viewModel.loadMore,
            ),
          ),
        ],
        if (!loaded.hasMore) const _Footer(),
      ],
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView.builder(
          padding: EdgeInsets.only(
            top: AppSizes.topContent,
            bottom: MediaQuery.paddingOf(context).bottom,
          ),
          itemCount: top.length + rows.length + footer.length,
          itemBuilder: (context, index) {
            if (index < top.length) return top[index];
            final at = index - top.length;
            if (at >= rows.length) return footer[at - rows.length];
            if (at >= rows.length - _prefetch &&
                loaded!.hasMore &&
                !viewModel.moreFailed) {
              // Depois do quadro: pedir a página avisa quem escuta.
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) unawaited(viewModel.loadMore());
              });
            }
            final (:group, :entry, :divider) = rows[at];
            if (group != null) {
              return SectionTitle(_groupName(group), top: 18, bottom: 2);
            }
            return Padding(
              key: ValueKey(entry!.id),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.screenMargin,
              ),
              child: SwipeToDelete(
                label: l10n.historyDelete,
                onDelete: () => viewModel.delete(entry),
                child: HistoryItem(
                  entry: entry,
                  matrix: viewModel.thumbnail(entry),
                  divider: divider,
                  deleteLabel: l10n.historyDelete,
                  onDelete: () => viewModel.delete(entry),
                  onTap: () => _open(entry),
                ),
              ),
            );
          },
          findChildIndexCallback: (key) {
            final id = (key as ValueKey<String>).value;
            final at = rows.indexWhere((row) => row.entry?.id == id);
            return at < 0 ? null : top.length + at;
          },
        ),
      ),
    );
  }
}

class _Padded extends StatelessWidget {
  const _Padded(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.screenMargin,
        12,
        AppSizes.screenMargin,
        0,
      ),
      child: child,
    );
  }
}

/// Só aparece se a leitura demorar, para nada piscar.
class _Loading extends StatefulWidget {
  const _Loading();

  @override
  State<_Loading> createState() => _LoadingState();
}

class _LoadingState extends State<_Loading> {
  late final Timer _timer;
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 300), () {
      setState(() => _shown = true);
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_shown) return const SizedBox.shrink();
    return Notice.neutral(
      AppLocalizations.of(context).historyLoading,
      live: true,
    );
  }
}

/// O histórico desligado com itens guardados.
class _OffBanner extends StatelessWidget {
  const _OffBanner({required this.onEnable});

  final VoidCallback onEnable;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSizes.screenMargin,
        12,
        AppSizes.screenMargin,
        0,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: colors.soft,
        borderRadius: BorderRadius.circular(AppRadii.control),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(
              l10n.historyOffBanner,
              style: AppText.support.copyWith(color: colors.ink),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: onEnable,
              child: Text(
                l10n.historyTurnOnShort,
                semanticsLabel: l10n.historyTurnOn,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSizes.screenMargin),
      padding: const EdgeInsets.only(top: 16),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: colors.line, width: AppSizes.divider),
        ),
      ),
      child: Text(
        AppLocalizations.of(context).historyFooter,
        style: AppText.support.copyWith(color: colors.secondary),
      ),
    );
  }
}
