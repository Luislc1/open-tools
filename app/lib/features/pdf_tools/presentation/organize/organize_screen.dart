import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/sharing/exported_files.dart';
import '../../../../core/sharing/file_sharer.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/motion.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/action_area.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/privacy_cover.dart';
import '../../../../shared/widgets/tool_header.dart';
import '../../domain/pdf_file_picker.dart';
import '../../domain/pdf_reader.dart';
import '../../domain/pdf_writer.dart';
import 'organize_grid.dart';
import 'organize_messages.dart';
import 'organize_panels.dart';
import 'organize_progress.dart';
import 'organize_ready.dart';
import 'organize_state.dart';
import 'organize_toolbar.dart';
import 'organize_view_model.dart';

/// Escolher um PDF, mexer nas páginas e entregar o arquivo novo.
class OrganizeScreen extends StatelessWidget {
  const OrganizeScreen({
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
      create: (_) => OrganizeViewModel(
        picker: picker,
        reader: reader,
        writer: writer,
        sharer: sharer,
        files: files,
        now: now,
      ),
      child: const _Organize(),
    );
  }
}

/// Abaixo destas alturas úteis, o que fica no pé rola junto com o conteúdo,
/// como com o teclado aberto numa tela pequena.
const _minHeightForFixedTools = 340.0;
const _minHeightForFixedAction = 240.0;

/// Com o motivo de "Excluir" desligado junto das ações.
const _minHeightForFixedReason = 420.0;

class _Organize extends StatefulWidget {
  const _Organize();

  @override
  State<_Organize> createState() => _OrganizeScreenState();
}

class _OrganizeScreenState extends State<_Organize>
    implements OrganizePageActions {
  late final OrganizeViewModel _viewModel;
  final _scroll = ScrollController();
  final _viewport = GlobalKey();
  final _band = GlobalKey();

  late OrganizeState _previous;
  PdfSource? _previousSource;
  var _quarter = 0;
  var _wasAllSelected = false;

  /// A escolha para a qual a faixa de perdas já foi mostrada.
  int? _seenSelection;

  EdgeDraggingAutoScroller? _autoScroller;
  Rect? _dragArea;

  @override
  void initState() {
    super.initState();
    _viewModel = context.read<OrganizeViewModel>()..addListener(_report);
    _previous = _viewModel.state;
  }

  @override
  void dispose() {
    _viewModel.removeListener(_report);
    dragEnded();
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

    if (_viewModel.allSelected && !_wasAllSelected) {
      _announce(l10n.pdfOrganizeAllSelected);
    }
    _wasAllSelected = _viewModel.allSelected;

    switch (state) {
      case OrganizeEditing(:final failure, :final whileGenerating):
        if (failure != null &&
            (previous is! OrganizeEditing || previous.failure != failure)) {
          _announce(
            failureMessage(
              l10n,
              failure,
              whileGenerating: whileGenerating,
              sourceBytes: _viewModel.source?.sizeInBytes ?? 0,
            ),
          );
          _showTop();
        } else if (previous is OrganizeRunning && failure == null) {
          _announce(l10n.pdfOrganizeCancelled);
        } else if (previous is OrganizeAdding) {
          _reportChosen(l10n);
        }
      case OrganizeAdding(:final copying):
        if (copying != null &&
            (previous is! OrganizeAdding || previous.copying == null)) {
          _announce(l10n.pdfOrganizeCopying);
          _showAction();
        }
      case OrganizeRunning():
        _reportRunning(l10n, state, previous);
      case OrganizeReady(:final shareFailure):
        if (previous is! OrganizeReady) {
          _announce(l10n.pdfOrganizeReady);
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
          OrganizeRefused.title(l10n, kept: source != null),
          refusalMessage(l10n, refusal),
          if (_viewModel.onlyFirst) l10n.pdfOrganizeOnlyFirst,
        ].join(' '),
      );
      _showTop();
    } else if (changed && source != null) {
      _announce(
        [
          l10n.pdfOrganizeChosen(isolated(source.name), source.pageCount),
          if (_viewModel.onlyFirst) l10n.pdfOrganizeOnlyFirst,
        ].join('. '),
      );
      _showTop();
    }
  }

  void _reportRunning(
    AppLocalizations l10n,
    OrganizeRunning state,
    OrganizeState previous,
  ) {
    final before = previous is OrganizeRunning ? previous : null;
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
          _announce(l10n.pdfOrganizeSaving);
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

  String _progressLabel(AppLocalizations l10n, OrganizeRunning state) {
    if (state.cancelling) {
      return state.progress is PdfSaving
          ? l10n.pdfOrganizeCancellingSave
          : l10n.pdfOrganizeCancelling;
    }
    return switch (state.progress) {
      null => l10n.pdfOrganizeGenerating,
      PdfSaving() => l10n.pdfOrganizeSaving,
      PdfProcessing(:final completed, :final total) =>
        l10n.pdfOrganizeGeneratingCount(completed, total),
    };
  }

  Duration get _scrollDuration =>
      reduceMotionOf(context) ? Duration.zero : AppMotion.barMarker;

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
      if (position.viewportDimension >= _minHeightForFixedAction / 2) return;
      _scroll.jumpTo(position.maxScrollExtent);
    });
  }

  @override
  void toggle(int number) => _viewModel.toggle(number);

  @override
  void move(int number, int to) {
    if (!_viewModel.movePage(number, to)) return;
    _announce(
      AppLocalizations.of(context)
          .pdfOrganizeMoved(number, to + 1, _viewModel.pages.length),
    );
  }

  void _moveSelection(int delta) {
    if (!_viewModel.moveSelection(delta)) return;
    final l10n = AppLocalizations.of(context);
    final pages = _viewModel.pages;
    final first = pages.indexWhere(
      (page) => _viewModel.isSelected(page.number),
    );
    _announce(
      _viewModel.selectedCount == 1
          ? l10n.pdfOrganizeMoved(pages[first].number, first + 1, pages.length)
          : l10n.pdfOrganizeMovedMany(_viewModel.selectedCount, first + 1),
    );
  }

  void _announceRotation(int quarterTurns, int count) {
    final l10n = AppLocalizations.of(context);
    _announce(
      quarterTurns > 0
          ? l10n.pdfOrganizeTurnedRight(count)
          : l10n.pdfOrganizeTurnedLeft(count),
    );
  }

  @override
  void rotate(int number, int quarterTurns) {
    if (_viewModel.rotatePage(number, quarterTurns)) {
      _announceRotation(quarterTurns, 1);
    }
  }

  void _rotateSelection(int quarterTurns) {
    if (_viewModel.rotateSelection(quarterTurns)) {
      _announceRotation(quarterTurns, _viewModel.selectedCount);
    }
  }

  void _announceDeleted(int count) =>
      _announce(AppLocalizations.of(context).pdfOrganizeDeleted(count));

  @override
  void delete(int number) {
    if (_viewModel.removePage(number)) _announceDeleted(1);
  }

  void _deleteSelection() {
    final count = _viewModel.removeSelection();
    if (count > 0) _announceDeleted(count);
  }

  void _undo() {
    if (_viewModel.undo()) {
      _announce(AppLocalizations.of(context).pdfOrganizeUndone);
    }
  }

  @override
  void dragStarted(BuildContext page) {
    _autoScroller = EdgeDraggingAutoScroller(
      Scrollable.of(page),
      onScrollViewScrolled: _autoScroll,
      velocityScalar: 30,
    );
  }

  @override
  void dragUpdated(Offset position) {
    _dragArea = Rect.fromCenter(center: position, width: 1, height: 96);
    _autoScroll();
  }

  void _autoScroll() {
    if (_dragArea case final area?) {
      _autoScroller?.startAutoScrollIfNecessary(area);
    }
  }

  @override
  void dragEnded() {
    _autoScroller?.stopAutoScroll();
    _autoScroller = null;
    _dragArea = null;
  }

  /// Se a faixa de perdas está inteira à vista.
  bool _bandVisible() {
    final band = _band.currentContext?.findRenderObject();
    final viewport = _viewport.currentContext?.findRenderObject();
    if (band is! RenderBox || viewport is! RenderBox) return false;
    final top = band.localToGlobal(Offset.zero, ancestor: viewport).dy;
    return top >= -0.5 && top + band.size.height <= viewport.size.height + 0.5;
  }

  /// Com a faixa fora da vista, o primeiro toque a mostra; o segundo extrai.
  void _extract() {
    final l10n = AppLocalizations.of(context);
    final source = _viewModel.source;
    if (source == null) return;
    final lines = lossLines(l10n, _viewModel.losses, name: source.name);
    final revision = _viewModel.selectionRevision;
    if (lines.isNotEmpty && _seenSelection != revision && !_bandVisible()) {
      _seenSelection = revision;
      if (_band.currentContext case final band?) {
        Scrollable.ensureVisible(band, duration: _scrollDuration);
      }
      _announce(l10n.pdfOrganizeBeforeExtract(lines.join(' ')));
      return;
    }
    _viewModel.extract();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final viewModel = context.watch<OrganizeViewModel>();
    final state = viewModel.state;
    return PopScope(
      // Voltar do "Pronto" é voltar às páginas.
      canPop: state is! OrganizeReady,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) viewModel.backToPages();
      },
      child: PrivacyCover(
        // O nome e as páginas do arquivo não vão para a miniatura do iPhone.
        active:
            viewModel.source != null ||
            viewModel.pendingName != null ||
            viewModel.refusal != null,
        child: Scaffold(
          body: Column(
            children: [
              _PdfHeader(title: l10n.pdfOrganizeTitle),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final fixed =
                        constraints.maxHeight >=
                        (viewModel.allSelected && state is! OrganizeReady
                            ? _minHeightForFixedReason
                            : _showsTools(viewModel)
                            ? _minHeightForFixedTools
                            : _minHeightForFixedAction);
                    final footer = Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Junto da ação, para aparecer com qualquer rolagem.
                        if (viewModel.allSelected && state is! OrganizeReady)
                          Notice.error(
                            l10n.pdfOrganizeAllSelected,
                            live: false,
                          ),
                        ActionArea(child: _action(l10n, viewModel)),
                      ],
                    );
                    return Column(
                      children: [
                        Expanded(
                          child: CustomScrollView(
                            key: _viewport,
                            controller: _scroll,
                            slivers: [
                              ..._content(l10n, viewModel),
                              if (!fixed) SliverToBoxAdapter(child: footer),
                            ],
                          ),
                        ),
                        if (fixed) footer,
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

  /// Se o pé da tela mostra as ações das escolhidas.
  static bool _showsTools(OrganizeViewModel viewModel) =>
      viewModel.selectedCount > 0 &&
      switch (viewModel.state) {
        OrganizeEditing(:final whileGenerating) => !whileGenerating,
        OrganizeRunning(:final visible) => !visible,
        _ => false,
      };

  List<Widget> _content(AppLocalizations l10n, OrganizeViewModel viewModel) {
    final state = viewModel.state;
    final source = viewModel.source;
    if (state is OrganizeReady) {
      return [
        SliverToBoxAdapter(
          child: OrganizeReadyContent(
            pageCount: state.pageCount,
            extractedFrom: state.extracted ? source!.name : null,
            sizeInBytes: state.sizeInBytes,
            name: viewModel.name,
            onRename: viewModel.rename,
            shareFailure: switch (state.shareFailure) {
              final failure? => shareFailureMessage(l10n, failure),
              null => null,
            },
          ),
        ),
      ];
    }
    final colors = context.colors;
    final locked =
        state is OrganizeAdding || state is OrganizeRunning && state.visible;
    final refusal = viewModel.refusal;
    final pending = viewModel.pendingName;
    final lines = source == null
        ? const <String>[]
        : lossLines(l10n, viewModel.losses, name: source.name);
    const side = EdgeInsets.symmetric(horizontal: AppSizes.screenMargin);
    final support = AppText.support.copyWith(color: colors.secondary);
    final selected = viewModel.selectedCount;
    return [
      SliverToBoxAdapter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (state case OrganizeEditing(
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
              OrganizeRefused(
                refusal: refusal,
                kept: source != null,
                onDismiss: viewModel.dismissRefusal,
              ),
            if (viewModel.onlyFirst)
              Notice.neutral(l10n.pdfOrganizeOnlyFirst, info: true),
            if (source != null)
              OrganizeFileCard(
                name: source.name,
                source: source,
                // Ocupado, o ViewModel ignora o toque.
                onChange: state is OrganizeRunning && state.visible
                    ? null
                    : viewModel.choose,
              )
            else if (pending != null)
              OrganizeFileCard(name: pending)
            else
              const OrganizeEmpty(),
            if (state case OrganizeRunning(visible: true))
              Notice.neutral(l10n.pdfOrganizeCancelNote, info: true),
            if (lines.isNotEmpty) OrganizeLosses(key: _band, lines: lines),
            if (source != null) ...[
              Padding(
                padding: side.copyWith(top: 14),
                child: Text(l10n.pdfOrganizeHint, style: support),
              ),
              Padding(
                padding: side.copyWith(top: 6),
                child: OrganizeStatusLine(
                  status: selected == 0
                      ? l10n.pdfOrganizePages(viewModel.pages.length)
                      : l10n.pdfOrganizeSelected(selected),
                  onClear: selected == 0 || locked
                      ? null
                      : viewModel.clearSelection,
                  onUndo: viewModel.canUndo && !locked ? _undo : null,
                ),
              ),
              if (selected > 1 && !viewModel.selectionIsBlock)
                Padding(
                  padding: side,
                  child: Text(l10n.pdfOrganizeMoveNeedsBlock, style: support),
                ),
            ],
          ],
        ),
      ),
      if (viewModel.thumbnails case final thumbnails?)
        OrganizeGrid(
          pages: viewModel.pages,
          isSelected: viewModel.isSelected,
          locked: locked,
          thumbnails: thumbnails,
          actions: this,
        ),
    ];
  }

  Widget _action(AppLocalizations l10n, OrganizeViewModel viewModel) {
    final choose = PrimaryButton(
      label: l10n.pdfOrganizeChoose,
      onPressed: viewModel.choose,
    );
    final generate = PrimaryButton(
      label: l10n.pdfOrganizeAction,
      onPressed: viewModel.generate,
    );
    final tools = OrganizeToolbar(
      onEarlier: viewModel.canMoveSelection(-1)
          ? () => _moveSelection(-1)
          : null,
      onLater: viewModel.canMoveSelection(1) ? () => _moveSelection(1) : null,
      onRotateLeft: () => _rotateSelection(-1),
      onRotateRight: () => _rotateSelection(1),
      onDelete: viewModel.allSelected ? null : _deleteSelection,
      onExtract: _extract,
    );
    final idle = viewModel.selectedCount > 0 ? tools : generate;
    final empty = viewModel.source == null;
    switch (viewModel.state) {
      case OrganizeAdding(:final copying?):
        return OrganizeProgress(
          label: l10n.pdfOrganizeCopying,
          fraction: copying.fraction,
          onCancel: viewModel.cancelChoosing,
        );
      case OrganizeAdding(slow: true):
        return PrimaryButton(
          label: l10n.pdfOrganizeReadingFile,
          onPressed: null,
          busy: true,
        );
      case OrganizeAdding():
        return empty ? choose : idle;
      case OrganizeEditing(:final whileGenerating):
        if (empty) return choose;
        if (whileGenerating) {
          return PrimaryButton(
            label: l10n.pdfOrganizeRetry,
            onPressed: viewModel.retry,
          );
        }
        return idle;
      case OrganizeRunning(visible: false):
        // Nos primeiros 300 ms, nada muda; um segundo toque é ignorado.
        return idle;
      case final OrganizeRunning running:
        final progress = running.progress;
        return OrganizeProgress(
          label: _progressLabel(l10n, running),
          fraction: switch (progress) {
            PdfSaving() => null,
            PdfProcessing(:final fraction) => fraction,
            null => 0,
          },
          onCancel: running.cancelling ? null : viewModel.cancelGeneration,
        );
      case OrganizeReady(share: OrganizeShare.done):
        return PrimaryButton(
          label: l10n.pdfOrganizeDone,
          onPressed: null,
          done: true,
        );
      case OrganizeReady():
        return PrimaryButton(
          label: l10n.pdfOrganizeShare,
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
