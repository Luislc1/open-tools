import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/action_area.dart';
import '../../../../shared/widgets/labeled_field.dart';
import '../../../../shared/widgets/line_icon.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/pressable.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/privacy_cover.dart';
import '../../../../shared/widgets/scaled_text.dart';
import '../../../../shared/widgets/secondary_button.dart';
import '../../domain/scan_export.dart';
import 'page_previews.dart';
import 'review_state.dart';
import 'review_view_model.dart';
import 'scanner_messages.dart';
import 'scanner_widgets.dart';

/// Escolher PDF ou JPEG, criar, e salvar ou compartilhar.
class ScannerExportScreen extends StatefulWidget {
  const ScannerExportScreen({super.key});

  @override
  State<ScannerExportScreen> createState() => _ScannerExportScreenState();
}

class _ScannerExportScreenState extends State<ScannerExportScreen> {
  late final ScannerViewModel _viewModel;
  final _scroll = ScrollController();
  late ExportState _previous;
  var _quarter = 0;

  @override
  void initState() {
    super.initState();
    _viewModel = context.read<ScannerViewModel>()..addListener(_report);
    _previous = _viewModel.export;
  }

  @override
  void dispose() {
    _viewModel.removeListener(_report);
    _scroll.dispose();
    super.dispose();
  }

  /// Diz ao VoiceOver o que mudou e traz para a vista o que surgiu.
  void _report() {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final state = _viewModel.export;
    final previous = _previous;
    _previous = state;
    switch (state) {
      case ExportIdle(:final failure?):
        if (previous is ExportRunning) {
          announce(
            context,
            exportFailureMessage(l10n, failure, _viewModel.format),
          );
          _showTop();
        }
      case ExportIdle():
        if (previous is ExportRunning && previous.cancelling) {
          announce(context, l10n.scannerCancelled);
        }
      case ExportRunning():
        if (previous is! ExportRunning) _quarter = 0;
        if (!state.visible) return;
        final appeared = previous is! ExportRunning || !previous.visible;
        final progress = state.progress;
        final quarter = progress is ScanProcessing
            ? (progress.fraction * 4).floor()
            : 4;
        if (appeared || quarter > _quarter) {
          announce(context, _progressLabel(l10n, state));
        }
        _quarter = quarter;
      case ExportReady(:final shareFailure):
        if (previous is! ExportReady) {
          announce(context, l10n.scannerReady);
          _showTop();
        } else if (shareFailure != null && previous.shareFailure == null) {
          announce(context, shareFailureMessage(l10n, shareFailure));
          _showTop();
        }
    }
  }

  void _showTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
    });
  }

  String _progressLabel(AppLocalizations l10n, ExportRunning state) {
    if (state.cancelling) return l10n.scannerCancelling;
    return switch (state.progress) {
      null => l10n.scannerPreparing,
      ScanSaving() => l10n.scannerSavingFile,
      ScanProcessing(:final completed, :final total) =>
        l10n.scannerPreparingCount(completed, total),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final viewModel = context.watch<ScannerViewModel>();
    final state = viewModel.export;
    return PopScope(
      // Voltar do "Pronto" é voltar à escolha do formato.
      canPop: state is! ExportReady,
      onPopInvokedWithResult: (didPop, _) {
        // Sair da tela cancela o que está sendo feito.
        viewModel.closeExport();
      },
      child: PrivacyCover(
        active: true,
        child: ScannerBody(
          title: l10n.scannerExport,
          controller: _scroll,
          keepActionFixed: state is ExportRunning && state.visible,
          action: ActionArea(child: _action(l10n, viewModel)),
          slivers: [
            SliverToBoxAdapter(
              child: state is ExportReady
                  ? _Ready(
                      ready: state,
                      name: viewModel.name,
                      names: viewModel.outputNames,
                      emptyName: !viewModel.canShare,
                      pageCount: viewModel.pages.length,
                      onRename: viewModel.rename,
                    )
                  : _options(l10n, viewModel),
            ),
          ],
        ),
      ),
    );
  }

  Widget _options(AppLocalizations l10n, ScannerViewModel viewModel) {
    final state = viewModel.export;
    final colors = context.colors;
    final pages = viewModel.pages;
    final locked = state is ExportRunning && state.visible;
    Widget option(ScanFormat format, String label, String note) =>
        _FormatOption(
          label: label,
          note: note,
          chosen: viewModel.format == format,
          onTap: state is ExportIdle ? () => viewModel.setFormat(format) : null,
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state case ExportIdle(:final failure?))
          Notice.error(
            exportFailureMessage(l10n, failure, viewModel.format),
            live: false,
          ),
        if (pages.isNotEmpty)
          _Summary(
            title: l10n.scannerPageCount(pages.length),
            detail: filterSummary(l10n, pages),
            thumbnail: PagePreview(
              previews: viewModel.previews,
              page: pages.first,
              side: PagePreviews.thumbnailSide,
            ),
          ),
        Padding(
          padding: scannerSide,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Text(
                l10n.scannerFormat,
                style: AppText.support.copyWith(color: colors.secondary),
              ),
              ScannerPair(
                // Lado a lado quando cabe.
                stacked:
                    MediaQuery.sizeOf(context).width < 390 ||
                    AppTextScale.of(context) >= AppTextScale.singleColumn,
                first: option(
                  ScanFormat.pdf,
                  l10n.scannerPdf,
                  l10n.scannerPdfNote(pages.length),
                ),
                second: option(
                  ScanFormat.jpeg,
                  l10n.scannerJpeg,
                  l10n.scannerJpegNote,
                ),
              ),
            ],
          ),
        ),
        Notice.neutral(l10n.scannerMetadata, info: true),
        if (locked) Notice.neutral(l10n.scannerCancelNote, info: true),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _action(AppLocalizations l10n, ScannerViewModel viewModel) {
    final create = viewModel.format == ScanFormat.pdf
        ? l10n.scannerCreatePdf
        : l10n.scannerCreateJpeg(viewModel.pages.length);
    switch (viewModel.export) {
      case ExportIdle(failure: ScanImageRejected()):
        return PrimaryButton(
          label: l10n.scannerBackToPages,
          onPressed: () => Navigator.of(context).maybePop(),
        );
      case ExportIdle(:final failure):
        return PrimaryButton(
          label: failure == null ? create : l10n.scannerRetry,
          onPressed: viewModel.pages.isEmpty ? null : viewModel.create,
        );
      case ExportRunning(visible: false):
        // Nos primeiros 300 ms, nada muda; um segundo toque é ignorado.
        return PrimaryButton(label: create, onPressed: viewModel.create);
      case final ExportRunning running:
        final progress = running.progress;
        return _Progress(
          label: _progressLabel(l10n, running),
          fraction: switch (progress) {
            ScanSaving() => null,
            ScanProcessing(:final fraction) => fraction,
            null => 0,
          },
          onCancel: running.cancelling ? null : viewModel.cancelExport,
        );
      case ExportReady(share: ShareStage.done):
        return PrimaryButton(
          label: l10n.scannerDone,
          onPressed: null,
          done: true,
        );
      case final ExportReady ready:
        return PrimaryButton(
          label: ready.format == ScanFormat.pdf
              ? l10n.scannerShare
              : l10n.scannerShareAll(ready.outputs.length),
          onPressed: viewModel.canShare ? viewModel.share : null,
        );
    }
  }
}

/// A primeira página, quantas são e os filtros.
class _Summary extends StatelessWidget {
  const _Summary({
    required this.title,
    required this.detail,
    required this.thumbnail,
  });

  final String title;
  final String detail;
  final Widget thumbnail;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final large = AppTextScale.of(context) >= AppTextScale.singleColumn;
    final text = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Semantics(
          header: true,
          child: ScaledText(
            title,
            style: AppText.headline.copyWith(color: colors.ink),
            maxScale: AppTextScale.large,
          ),
        ),
        Text(detail, style: AppText.support.copyWith(color: colors.secondary)),
      ],
    );
    final sheet = ExcludeSemantics(
      child: SizedBox(width: 84, height: 110, child: thumbnail),
    );
    return Padding(
      padding: scannerSide.copyWith(top: 20, bottom: 18),
      child: large
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 16,
              children: [sheet, text],
            )
          : Row(
              spacing: 16,
              children: [
                sheet,
                Expanded(child: text),
              ],
            ),
    );
  }
}

class _FormatOption extends StatelessWidget {
  const _FormatOption({
    required this.label,
    required this.note,
    required this.chosen,
    required this.onTap,
  });

  final String label;
  final String note;
  final bool chosen;

  /// Sem valor, a escolha não muda.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: onTap != null,
        selected: chosen,
        inMutuallyExclusiveGroup: true,
        child: Pressable(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 64),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            // Por cima, para o traço grosso não mudar o tamanho.
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.control),
              border: Border.all(
                color: chosen ? colors.ink : colors.control,
                width: chosen ? AppSizes.currentBorder : AppSizes.controlBorder,
              ),
            ),
            child: Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: AppText.body.copyWith(
                          color: colors.ink,
                          fontWeight: chosen
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                      Text(
                        note,
                        style: AppText.support.copyWith(
                          color: colors.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
                // O lugar fica, para o texto não mudar de linha.
                Visibility.maintain(
                  visible: chosen,
                  child: LineIcon(LineIcons.check, color: colors.ink, size: 20),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// O que está sendo feito, o trilho e Cancelar. Nada se anima.
class _Progress extends StatelessWidget {
  const _Progress({required this.label, this.fraction, this.onCancel});

  final String label;

  /// Sem valor, não dá para medir.
  final double? fraction;

  /// Sem valor, o cancelamento já foi pedido.
  final VoidCallback? onCancel;

  static const _height = 10.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final fraction = this.fraction;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          children: [
            Text(label, style: AppText.bodyStrong.copyWith(color: colors.ink)),
            if (fraction != null)
              Text(
                l10n.scannerPercent((fraction * 100).floor()),
                style: AppText.body.copyWith(color: colors.secondary),
              ),
          ],
        ),
        ExcludeSemantics(
          child: Container(
            height: _height,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(_height / 2),
              color: fraction == null ? colors.control : null,
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(_height / 2),
              border: Border.all(color: colors.control),
            ),
            child: fraction == null
                ? null
                : FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: fraction,
                    child: ColoredBox(color: colors.ink),
                  ),
          ),
        ),
        if (onCancel case final cancel?)
          SecondaryButton(label: l10n.scannerCancel, onPressed: cancel),
      ],
    );
  }
}

/// O que foi criado e o nome com que sai.
class _Ready extends StatefulWidget {
  const _Ready({
    required this.ready,
    required this.name,
    required this.names,
    required this.emptyName,
    required this.pageCount,
    required this.onRename,
  });

  final ExportReady ready;
  final String name;
  final List<String> names;
  final bool emptyName;
  final int pageCount;
  final ValueChanged<String> onRename;

  @override
  State<_Ready> createState() => _ReadyState();
}

class _ReadyState extends State<_Ready> {
  late final _controller = TextEditingController(text: widget.name);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final ExportReady(:format, :sizeInBytes, :shareFailure) = widget.ready;
    final pdf = format == ScanFormat.pdf;
    final count = widget.ready.outputs.length;
    final size = sizeInBytes == null ? null : megabytes(sizeInBytes);
    final empty = widget.emptyName;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // No topo, para aparecer mesmo em tela pequena e com fonte grande.
        if (shareFailure != null)
          Notice.error(shareFailureMessage(l10n, shareFailure), live: false),
        Padding(
          padding: scannerSide.copyWith(top: 20, bottom: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              Semantics(
                header: true,
                child: ScaledText(
                  pdf ? l10n.scannerPdfReady : l10n.scannerImagesReady(count),
                  style: AppText.headline.copyWith(color: colors.ink),
                  maxScale: AppTextScale.large,
                ),
              ),
              Text(
                pdf
                    ? size == null
                          ? l10n.scannerPageCount(widget.pageCount)
                          : l10n.scannerPdfDetails(widget.pageCount, size)
                    : size == null
                    ? l10n.scannerJpeg
                    : l10n.scannerJpegDetails(size),
                style: AppText.support.copyWith(color: colors.secondary),
              ),
            ],
          ),
        ),
        LabeledField(
          // O aviso acima não recria o campo.
          key: const ValueKey('nome'),
          label: pdf ? l10n.scannerFileName : l10n.scannerFileNameStart,
          controller: _controller,
          autocorrect: false,
          textInputAction: TextInputAction.done,
          onChanged: widget.onRename,
          errorText: empty ? l10n.scannerFileNameEmpty : null,
          trailing: pdf
              ? ExcludeSemantics(
                  child: Text(
                    '.pdf',
                    style: AppText.body.copyWith(color: colors.secondary),
                  ),
                )
              : null,
        ),
        // A lista é curta na tela: a folha do iOS leva todas.
        if (!pdf && !empty)
          for (final (i, name) in widget.names.take(_listed).indexed)
            Padding(
              padding: scannerSide.copyWith(top: 10),
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: AppText.bodyStrong.copyWith(color: colors.ink),
                    ),
                    Text(
                      l10n.scannerPageNumber(i + 1),
                      style: AppText.support.copyWith(color: colors.secondary),
                    ),
                  ],
                ),
              ),
            ),
        if (!pdf && !empty && count > _listed)
          Padding(
            padding: scannerSide.copyWith(top: 10),
            child: Text(
              l10n.scannerMoreFiles(count - _listed),
              style: AppText.support.copyWith(color: colors.secondary),
            ),
          ),
        Notice.neutral(l10n.scannerNotKept, info: true),
        const SizedBox(height: 8),
      ],
    );
  }

  static const _listed = 5;
}
