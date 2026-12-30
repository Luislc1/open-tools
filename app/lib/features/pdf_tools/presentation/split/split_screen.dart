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
import '../../../../shared/widgets/tool_header.dart';
import '../../domain/pdf_file_picker.dart';
import '../../domain/pdf_reader.dart';
import '../../domain/pdf_writer.dart';
import 'split_form.dart';
import 'split_messages.dart';
import 'split_progress.dart';
import 'split_ready.dart';
import 'split_state.dart';
import 'split_view_model.dart';

/// Escolher um PDF, dizer como dividir e entregar os arquivos.
class SplitScreen extends StatelessWidget {
  const SplitScreen({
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

  /// Onde os PDFs gerados são descartados.
  final ExportedFiles files;
  final DateTime Function() now;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => SplitViewModel(
        picker: picker,
        reader: reader,
        writer: writer,
        sharer: sharer,
        files: files,
        now: now,
      ),
      child: const _Split(),
    );
  }
}

/// Abaixo desta altura útil, a ação rola junto com o conteúdo.
const _minHeightForFixedAction = 420.0;

/// No "Pronto" a lista pode ter milhares de linhas, e a ação só rola quando
/// nem ela caberia, como com o teclado aberto numa tela pequena.
const _minHeightForReadyAction = 240.0;

class _Split extends StatefulWidget {
  const _Split();

  @override
  State<_Split> createState() => _SplitScreenState();
}

class _SplitScreenState extends State<_Split> {
  late final SplitViewModel _viewModel;
  final _scroll = ScrollController();

  late SplitState _previous;
  PdfSource? _previousSource;
  var _quarter = 0;

  @override
  void initState() {
    super.initState();
    _viewModel = context.read<SplitViewModel>()..addListener(_report);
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
      case SplitEditing(:final failure, :final whileGenerating):
        if (failure != null &&
            (previous is! SplitEditing || previous.failure != failure)) {
          _announce(
            failureMessage(
              l10n,
              failure,
              whileGenerating: whileGenerating,
              sourceBytes: _viewModel.source?.sizeInBytes ?? 0,
            ),
          );
          _showTop();
        } else if (previous is SplitRunning && failure == null) {
          _announce(l10n.pdfSplitCancelled);
        } else if (previous is SplitAdding) {
          _reportChosen(l10n);
        }
      case SplitAdding(:final copying):
        if (copying != null &&
            (previous is! SplitAdding || previous.copying == null)) {
          _announce(l10n.pdfSplitCopying);
          _showAction();
        }
      case SplitRunning():
        _reportRunning(l10n, state, previous);
      case SplitReady(:final outputs, :final shareFailure):
        if (previous is! SplitReady) {
          _announce(l10n.pdfSplitReady(outputs.length));
          _showTop();
        } else if (shareFailure != null && previous.shareFailure == null) {
          _announce(shareFailureMessage(l10n, shareFailure));
          _showTop();
        }
    }
  }

  /// Um anúncio só, ao fim da leitura: um segundo atropelaria o primeiro.
  void _reportChosen(AppLocalizations l10n) {
    final refusal = _viewModel.refusal;
    final source = _viewModel.source;
    final changed = !identical(source, _previousSource);
    _previousSource = source;
    if (refusal != null) {
      _announce(
        [
          SplitRefused.title(l10n, kept: source != null),
          refusalMessage(l10n, refusal),
          if (_viewModel.onlyFirst) l10n.pdfSplitOnlyFirst,
        ].join(' '),
      );
      _showTop();
    } else if (changed && source != null) {
      _announce(
        [
          l10n.pdfSplitChosen(isolated(source.name), source.pageCount),
          if (_viewModel.onlyFirst) l10n.pdfSplitOnlyFirst,
        ].join('. '),
      );
      _showTop();
    }
  }

  void _reportRunning(
    AppLocalizations l10n,
    SplitRunning state,
    SplitState previous,
  ) {
    final before = previous is SplitRunning ? previous : null;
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
          _announce(l10n.pdfSplitSaving);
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

  String _progressLabel(AppLocalizations l10n, SplitRunning state) {
    if (state.cancelling) {
      return state.progress is PdfSaving
          ? l10n.pdfSplitCancellingSave
          : l10n.pdfSplitCancelling;
    }
    return switch (state.progress) {
      null => l10n.pdfSplitSplitting,
      PdfSaving() => l10n.pdfSplitSaving,
      PdfProcessing(:final completed, :final total) =>
        l10n.pdfSplitSplittingCount(completed, total),
    };
  }

  /// Ao terminar de digitar, aparece o erro ou é dito o que vai sair.
  void _leaveRanges() {
    // Trocar de modo também tira o foco, e quem fala é [_setMode].
    if (!mounted || _viewModel.mode != SplitMode.ranges) return;
    final l10n = AppLocalizations.of(context);
    // O erro é uma região viva do campo: anunciar aqui o diria duas vezes.
    if (_viewModel.leaveRanges()) return;
    if (_viewModel.state is SplitEditing) {
      if (_viewModel.plan case final plan?) {
        _announce(previewTitle(l10n, _viewModel.mode, plan.parts.length));
      }
    }
  }

  void _setMode(SplitMode mode) {
    if (mode == _viewModel.mode) return;
    // Sai do campo antes, para o anúncio ser o do modo novo.
    FocusManager.instance.primaryFocus?.unfocus();
    _viewModel.setMode(mode);
    final plan = _viewModel.plan;
    if (_viewModel.mode == mode && plan != null) {
      _announce(
        previewTitle(AppLocalizations.of(context), mode, plan.parts.length),
      );
    }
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
    final viewModel = context.watch<SplitViewModel>();
    final state = viewModel.state;
    return PopScope(
      // Voltar do "Pronto" é voltar à escolha.
      canPop: state is! SplitReady,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) viewModel.backToForm();
      },
      child: PrivacyCover(
        // O nome e a miniatura do arquivo não vão para a do iPhone.
        active:
            viewModel.source != null ||
            viewModel.pendingName != null ||
            viewModel.refusal != null,
        child: Scaffold(
          body: Column(
            children: [
              _PdfHeader(title: l10n.pdfSplitTitle),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    // Com fonte grande a ação rola junto, menos o andamento:
                    // Cancelar fica sempre à vista.
                    final fixed = state is SplitReady
                        ? constraints.maxHeight >= _minHeightForReadyAction
                        : (AppTextScale.of(context) <
                                      AppTextScale.singleColumn ||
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

  static bool _showsProgress(SplitState state) => switch (state) {
    SplitRunning(:final visible) => visible,
    SplitAdding(:final copying) => copying != null,
    _ => false,
  };

  List<Widget> _content(AppLocalizations l10n, SplitViewModel viewModel) {
    final state = viewModel.state;
    final source = viewModel.source;
    if (state is SplitReady) {
      // Sem o começo, não há nomes a mostrar: o campo pede um.
      final named = viewModel.name.trim().isNotEmpty;
      final names = viewModel.fileNames;
      final parts = viewModel.plan!.parts;
      return [
        SliverToBoxAdapter(
          child: SplitReadyHeader(
            count: names.length,
            sourceName: source!.name,
            name: viewModel.name,
            onRename: viewModel.rename,
            shareFailure: switch (state.shareFailure) {
              final failure? => shareFailureMessage(l10n, failure),
              null => null,
            },
          ),
        ),
        // Podem ser milhares: só os que aparecem são montados.
        SliverList.builder(
          itemCount: named ? names.length : 0,
          itemBuilder: (context, index) =>
              SplitOutputRow(name: names[index], part: parts[index]),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Notice.neutral(l10n.pdfSplitNotKept, info: true),
          ),
        ),
      ];
    }
    final running = state is SplitRunning;
    final locked = state is SplitRunning && state.visible;
    final refusal = viewModel.refusal;
    final pending = viewModel.pendingName;
    final plan = viewModel.plan;
    final failure = viewModel.rangeFailure;
    final losses = viewModel.losses;
    return [
      SliverToBoxAdapter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (state case SplitEditing(
              :final failure?,
              :final whileGenerating,
            ))
              Notice.error(
                failureMessage(
                  l10n,
                  failure,
                  whileGenerating: whileGenerating,
                  sourceBytes: source?.sizeInBytes ?? 0,
                ),
                live: false,
              ),
            if (refusal != null)
              SplitRefused(
                refusal: refusal,
                kept: source != null,
                onDismiss: viewModel.dismissRefusal,
              ),
            if (viewModel.onlyFirst)
              Notice.neutral(l10n.pdfSplitOnlyFirst, info: true),
            if (source != null)
              SplitFileCard(
                name: source.name,
                source: source,
                thumbnail: viewModel.thumbnail,
                // Ocupado, o ViewModel ignora o toque.
                onChange: locked ? null : viewModel.choose,
              )
            else if (pending != null)
              SplitFileCard(name: pending)
            else
              const _Empty(),
          ],
        ),
      ),
      if (source != null)
        SliverToBoxAdapter(
          // Gerando, o plano não muda.
          child: ExcludeFocus(
            excluding: running,
            child: IgnorePointer(
              ignoring: running,
              child: SplitForm(
                mode: viewModel.mode,
                ranges: viewModel.ranges,
                pageCount: source.pageCount,
                onMode: _setMode,
                onRanges: viewModel.setRanges,
                onLeave: _leaveRanges,
                error: failure == null
                    ? null
                    : rangeMessage(l10n, failure, ranges: viewModel.ranges),
              ),
            ),
          ),
        ),
      if (source != null)
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (plan != null)
                SplitPreview(
                  mode: viewModel.mode,
                  parts: plan.parts,
                  names: viewModel.fileNames,
                ),
              if (losses.isNotEmpty)
                SplitLosses(name: source.name, losses: losses),
              if (locked) Notice.neutral(l10n.pdfSplitCancelNote, info: true),
              const SizedBox(height: 8),
            ],
          ),
        ),
    ];
  }

  Widget _action(AppLocalizations l10n, SplitViewModel viewModel) {
    final count = viewModel.plan?.parts.length;
    final label = switch (count) {
      null => l10n.pdfSplitAction,
      1 => l10n.pdfSplitActionOne,
      final count => l10n.pdfSplitActionCount(count),
    };
    final splitButton = PrimaryButton(
      label: label,
      onPressed: count == null ? null : viewModel.split,
    );
    final choose = PrimaryButton(
      label: l10n.pdfSplitChoose,
      onPressed: viewModel.choose,
    );
    final empty = viewModel.source == null;
    switch (viewModel.state) {
      case SplitAdding(:final copying?):
        return SplitProgress(
          label: l10n.pdfSplitCopying,
          fraction: copying.fraction,
          onCancel: viewModel.cancelChoosing,
        );
      case SplitAdding(slow: true):
        return PrimaryButton(
          label: l10n.pdfSplitReadingFile,
          onPressed: null,
          busy: true,
        );
      case SplitAdding():
        return empty ? choose : splitButton;
      case SplitEditing(:final whileGenerating):
        if (empty) return choose;
        if (whileGenerating && count != null) {
          return PrimaryButton(
            label: l10n.pdfSplitRetry,
            onPressed: viewModel.split,
          );
        }
        return splitButton;
      case SplitRunning(visible: false):
        // Nos primeiros 300 ms, nada muda; um segundo toque é ignorado.
        return splitButton;
      case final SplitRunning running:
        final progress = running.progress;
        return SplitProgress(
          label: _progressLabel(l10n, running),
          fraction: switch (progress) {
            PdfSaving() => null,
            PdfProcessing(:final fraction) => fraction,
            null => 0,
          },
          onCancel: running.cancelling ? null : viewModel.cancelSplit,
        );
      case SplitReady(share: SplitShare.done):
        return PrimaryButton(
          label: l10n.pdfSplitDone,
          onPressed: null,
          done: true,
        );
      case SplitReady(:final outputs):
        return PrimaryButton(
          label: outputs.length == 1
              ? l10n.pdfSplitShare
              : l10n.pdfSplitShareCount(outputs.length),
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
      scannerPlate: colors.scannerPlate,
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
                  LineIcons.pdf,
                  color: colors.secondary,
                  size: AppSizes.largeIcon,
                ),
              ),
            ),
          ),
          const SizedBox(height: 22),
          ScaledText(
            l10n.pdfSplitEmptyTitle,
            style: AppText.headline.copyWith(color: colors.ink),
            maxScale: AppTextScale.large,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.pdfSplitEmptyMessage,
            style: AppText.support.copyWith(color: colors.secondary),
          ),
        ],
      ),
    );
  }
}
