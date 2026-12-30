import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/sharing/exported_files.dart';
import '../../../../core/sharing/file_sharer.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/motion.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/action_area.dart';
import '../../../../shared/widgets/dashed_border.dart';
import '../../../../shared/widgets/line_icon.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/privacy_cover.dart';
import '../../../../shared/widgets/scaled_text.dart';
import '../../../../shared/widgets/secondary_button.dart';
import '../../../../shared/widgets/tool_header.dart';
import '../../domain/pdf_file_picker.dart';
import '../../domain/pdf_reader.dart';
import '../../domain/pdf_writer.dart';
import 'merge_icons.dart';
import 'merge_list.dart';
import 'merge_messages.dart';
import 'merge_progress.dart';
import 'merge_ready.dart';
import 'merge_state.dart';
import 'merge_view_model.dart';

/// Escolher PDFs, ordenar, unir e entregar o resultado.
class MergeScreen extends StatelessWidget {
  const MergeScreen({
    super.key,
    required this.picker,
    required this.reader,
    required this.writer,
    required this.sharer,
    required this.files,
    this.now = DateTime.now,
  });

  final PdfFilePicker picker;
  final PdfReader reader;
  final PdfWriter writer;
  final FileSharer sharer;

  /// Onde o PDF gerado é descartado.
  final ExportedFiles files;
  final DateTime Function() now;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => MergeViewModel(
        picker: picker,
        reader: reader,
        writer: writer,
        sharer: sharer,
        files: files,
        now: now,
      ),
      child: const _Merge(),
    );
  }
}

/// Abaixo desta altura útil, a ação rola junto com o conteúdo.
const _minHeightForFixedAction = 420.0;

class _Merge extends StatefulWidget {
  const _Merge();

  @override
  State<_Merge> createState() => _MergeState();
}

class _MergeState extends State<_Merge> {
  late final MergeViewModel _viewModel;
  final _scroll = ScrollController();

  /// Uma chave global por arquivo: a lista troca a linha de lugar sem a
  /// recriar, e o foco do VoiceOver acompanha.
  final _rows = <int, GlobalKey>{};

  late MergeState _previous;
  var _quarter = 0;

  @override
  void initState() {
    super.initState();
    _viewModel = context.read<MergeViewModel>()..addListener(_report);
    _previous = _viewModel.state;
  }

  @override
  void dispose() {
    _viewModel.removeListener(_report);
    _scroll.dispose();
    super.dispose();
  }

  void _announce(String message) => SemanticsService.sendAnnouncement(
    View.of(context),
    message,
    Directionality.of(context),
  );

  /// Diz ao VoiceOver o que mudou e traz para a vista o que surgiu.
  void _report() {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final state = _viewModel.state;
    final previous = _previous;
    _previous = state;

    switch (state) {
      case MergeEditing(:final failure, :final whileGenerating):
        if (failure != null &&
            (previous is! MergeEditing || previous.failure != failure)) {
          _announce(
            failureMessage(
              l10n,
              failure,
              whileGenerating: whileGenerating,
              sourceBytes: _viewModel.totalBytes,
            ),
          );
          _showTop();
        } else if (previous is MergeRunning && failure == null) {
          _announce(l10n.pdfMergeCancelled);
        } else if (previous is MergeAdding) {
          _reportAdded(l10n);
        }
      case MergeAdding(:final copying):
        if (copying != null &&
            (previous is! MergeAdding || previous.copying == null)) {
          _announce(l10n.pdfMergeCopying);
          _showAction();
        }
      case MergeRunning():
        _reportRunning(l10n, state, previous);
      case MergeReady(:final shareFailure):
        if (previous is! MergeReady) {
          _announce(l10n.pdfMergeReady);
          _showTop();
        } else if (shareFailure != null && previous.shareFailure == null) {
          _announce(shareFailureMessage(l10n, shareFailure));
        }
    }
  }

  /// Um anúncio só, ao fim da leitura: um segundo atropelaria o primeiro.
  void _reportAdded(AppLocalizations l10n) {
    final refusals = _viewModel.refusals;
    final count = _viewModel.items.length;
    if (refusals.isNotEmpty) {
      _announce(
        [
          MergeRefused.title(l10n, refusals.length, othersStayed: count > 0),
          for (final refusal in refusals) refusalMessage(l10n, refusal),
        ].join(' '),
      );
      _showTop();
    } else if (count > 0) {
      _announce(l10n.pdfMergeCount(count));
    }
  }

  void _reportRunning(
    AppLocalizations l10n,
    MergeRunning state,
    MergeState previous,
  ) {
    final before = previous is MergeRunning ? previous : null;
    if (before == null) _quarter = 0;
    if (!state.visible) return;
    if (state.cancelling) {
      if (!(before?.cancelling ?? false)) {
        _announce(_progressLabel(l10n, state));
      }
      return;
    }
    final appeared = !(before?.visible ?? false);
    switch (state.progress) {
      case PdfSaving():
        if (appeared || before?.progress is! PdfSaving) {
          _announce(l10n.pdfMergeSaving);
        }
      case final progress:
        final fraction = progress is PdfProcessing ? progress.fraction : 0.0;
        final quarter = (fraction * 4).floor();
        if (appeared || quarter > _quarter) {
          _announce(_progressLabel(l10n, state));
        }
        _quarter = quarter;
    }
    if (appeared) _showAction();
  }

  String _progressLabel(AppLocalizations l10n, MergeRunning state) {
    if (state.cancelling) {
      return state.progress is PdfSaving
          ? l10n.pdfMergeCancellingSave
          : l10n.pdfMergeCancelling;
    }
    return switch (state.progress) {
      null => l10n.pdfMergeMerging,
      PdfSaving() => l10n.pdfMergeSaving,
      PdfProcessing(:final completed, :final total) =>
        l10n.pdfMergeMergingCount(completed, total),
    };
  }

  void _showTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients || _scroll.offset <= 0) return;
      if (reduceMotionOf(context)) {
        _scroll.jumpTo(0);
      } else {
        _scroll.animateTo(0, duration: AppMotion.barMarker, curve: Curves.ease);
      }
    });
  }

  /// Onde a ação rola com o conteúdo, o andamento está no fim.
  void _showAction() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final position = _scroll.position;
      // Em tela alta o bastante, a ação fica fixa e nada precisa rolar.
      if (position.viewportDimension >= _minHeightForFixedAction / 2) return;
      _scroll.jumpTo(position.maxScrollExtent);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final viewModel = context.watch<MergeViewModel>();
    final state = viewModel.state;
    return PopScope(
      // Voltar do "Pronto" é voltar à lista.
      canPop: state is! MergeReady,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) viewModel.backToList();
      },
      child: PrivacyCover(
        // Os nomes dos arquivos não vão para a miniatura do iPhone.
        active:
            state is MergeReady ||
            viewModel.items.isNotEmpty ||
            viewModel.refusals.isNotEmpty,
        child: Scaffold(
          body: Column(
            children: [
              _PdfHeader(title: l10n.pdfMergeTitle),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    // Com fonte grande a ação rola junto, menos o andamento:
                    // Cancelar fica sempre à vista.
                    final fixed =
                        (AppTextScale.of(context) < AppTextScale.singleColumn ||
                            _showsProgress(state)) &&
                        constraints.maxHeight >= _minHeightForFixedAction;
                    final action = ActionArea(child: _action(l10n, viewModel));
                    return Column(
                      children: [
                        Expanded(
                          child: CustomScrollView(
                            controller: _scroll,
                            slivers: [
                              ..._content(l10n, viewModel),
                              if (!fixed) SliverToBoxAdapter(child: action),
                            ],
                          ),
                        ),
                        if (fixed) action,
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static bool _showsProgress(MergeState state) => switch (state) {
    MergeRunning(:final visible) => visible,
    MergeAdding(:final copying) => copying != null,
    _ => false,
  };

  List<Widget> _content(AppLocalizations l10n, MergeViewModel viewModel) {
    final state = viewModel.state;
    if (state is MergeReady) {
      return [
        SliverToBoxAdapter(
          child: MergeReadyContent(
            ready: state,
            name: viewModel.name,
            onRename: viewModel.rename,
          ),
        ),
      ];
    }
    final colors = context.colors;
    final items = viewModel.items;
    final refusals = viewModel.refusals;
    final locked = state is MergeRunning && state.visible;
    final losses = viewModel.losses;
    final support = AppText.support.copyWith(color: colors.secondary);
    const side = EdgeInsets.symmetric(horizontal: AppSizes.screenMargin);
    return [
      SliverToBoxAdapter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (state case MergeEditing(
              :final failure?,
              :final whileGenerating,
            ))
              Notice.error(
                failureMessage(
                  l10n,
                  failure,
                  whileGenerating: whileGenerating,
                  sourceBytes: viewModel.totalBytes,
                ),
                live: false,
              ),
            if (refusals.isNotEmpty)
              MergeRefused(
                refusals: refusals,
                othersStayed: items.isNotEmpty,
                onDismiss: viewModel.dismissRefusals,
              ),
            if (items.isNotEmpty)
              Padding(
                padding: side.copyWith(top: 16, bottom: 4),
                child: Text(l10n.pdfMergeCount(items.length), style: support),
              )
            else
              const _Empty(),
          ],
        ),
      ),
      SliverPadding(
        // A alça e o tirar avançam na margem, como no desenho.
        padding: const EdgeInsets.symmetric(horizontal: 8),
        sliver: SliverReorderableList(
          itemCount: items.length,
          onReorderItem: viewModel.move,
          proxyDecorator: (child, _, _) => Material(
            color: colors.background,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.control),
              side: BorderSide(
                color: colors.ink,
                width: AppSizes.currentBorder,
              ),
            ),
            child: child,
          ),
          itemBuilder: (context, index) => MergeRow(
            key: _rows.putIfAbsent(items[index].id, GlobalKey.new),
            item: items[index],
            index: index,
            count: items.length,
            locked: locked,
            onMove: (to) {
              final name = items[index].name;
              if (!viewModel.move(index, to)) return;
              _announce(
                l10n.pdfMergeMoved(isolated(name), to + 1, items.length),
              );
            },
            onRemove: () {
              final item = items[index];
              if (!viewModel.remove(item.id)) return;
              _announce(l10n.pdfMergeRemoved(isolated(item.name)));
            },
          ),
        ),
      ),
      if (items.isNotEmpty)
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!locked)
                Padding(
                  padding: side.copyWith(top: 8),
                  child: SecondaryButton(
                    label: l10n.pdfMergeAdd,
                    // Ocupado, o ViewModel ignora o toque.
                    onPressed: viewModel.addFiles,
                  ),
                ),
              if (losses.isNotEmpty) MergeLosses(items: items, losses: losses),
              if (locked)
                Notice.neutral(l10n.pdfMergeCancelNote, info: true)
              else
                Padding(
                  padding: side.copyWith(top: 14),
                  child: Text(l10n.pdfMergeOrderNote, style: support),
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
    ];
  }

  Widget _action(AppLocalizations l10n, MergeViewModel viewModel) {
    final items = viewModel.items;
    final empty = items.isEmpty;
    final mergeButton = PrimaryButton(
      label: items.length < MergeViewModel.minFiles
          ? l10n.pdfMergeAction
          : l10n.pdfMergeActionCount(items.length),
      onPressed: viewModel.canMerge ? viewModel.merge : null,
    );
    final choose = PrimaryButton(
      label: l10n.pdfMergeChoose,
      onPressed: viewModel.addFiles,
    );
    switch (viewModel.state) {
      case MergeAdding(:final copying?):
        return MergeProgress(
          label: l10n.pdfMergeCopying,
          fraction: copying.fraction,
          onCancel: viewModel.cancelAdding,
        );
      case MergeAdding(slow: true):
        return PrimaryButton(
          label: l10n.pdfMergeReading,
          onPressed: null,
          busy: true,
        );
      case MergeAdding():
        return empty ? choose : mergeButton;
      case MergeEditing(:final whileGenerating):
        if (empty) return choose;
        if (whileGenerating && viewModel.canMerge) {
          return PrimaryButton(
            label: l10n.pdfMergeRetry,
            onPressed: viewModel.merge,
          );
        }
        if (items.length >= MergeViewModel.minFiles) return mergeButton;
        return Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 10,
          children: [
            Text(
              l10n.pdfMergeNeedTwo,
              style: AppText.support.copyWith(color: context.colors.secondary),
            ),
            mergeButton,
          ],
        );
      case MergeRunning(visible: false):
        // Nos primeiros 300 ms, nada muda; um segundo toque é ignorado.
        return PrimaryButton(
          label: l10n.pdfMergeActionCount(items.length),
          onPressed: viewModel.merge,
        );
      case final MergeRunning running:
        final progress = running.progress;
        return MergeProgress(
          label: _progressLabel(l10n, running),
          fraction: switch (progress) {
            PdfSaving() => null,
            PdfProcessing(:final fraction) => fraction,
            null => 0,
          },
          onCancel: running.cancelling ? null : viewModel.cancelMerge,
        );
      case MergeReady(share: MergeShare.done):
        return PrimaryButton(
          label: l10n.pdfMergeDone,
          onPressed: null,
          done: true,
        );
      case MergeReady():
        return PrimaryButton(
          label: l10n.pdfMergeShare,
          onPressed: viewModel.name.trim().isEmpty ? null : viewModel.share,
        );
    }
  }
}

/// O cabeçalho comum na cor do PDF.
class _PdfHeader extends StatelessWidget {
  const _PdfHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final pdf = AppColors(
      background: colors.background,
      ink: colors.ink,
      secondary: colors.secondary,
      line: colors.line,
      control: colors.control,
      soft: colors.soft,
      error: colors.error,
      plate: colors.pdfPlate,
      pdfPlate: colors.pdfPlate,
      onPlate: colors.onPlate,
      shortcut: colors.shortcut,
      onShortcut: colors.onShortcut,
      disabled: colors.disabled,
      glass: colors.glass,
      opaqueBar: colors.opaqueBar,
    );
    return Theme(
      data: Theme.of(context).copyWith(extensions: [pdf]),
      child: ToolHeader(title: title),
    );
  }
}

/// A folha tracejada de quando nada foi escolhido.
class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.screenMargin,
        28,
        AppSizes.screenMargin,
        12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CustomPaint(
            painter: DashedBorderPainter(colors.control),
            child: SizedBox(
              width: 92,
              height: 120,
              child: Center(
                child: LineIcon(
                  mergeIcon,
                  color: colors.secondary,
                  size: AppSizes.largeIcon,
                ),
              ),
            ),
          ),
          const SizedBox(height: 22),
          ScaledText(
            l10n.pdfMergeEmptyTitle,
            style: AppText.headline.copyWith(color: colors.ink),
            maxScale: AppTextScale.large,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.pdfMergeEmptyMessage,
            style: AppText.support.copyWith(color: colors.secondary),
          ),
        ],
      ),
    );
  }
}
