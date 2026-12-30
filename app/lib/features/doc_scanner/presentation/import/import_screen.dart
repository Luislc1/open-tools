import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/photos/photo_picker.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/action_area.dart';
import '../../../../shared/widgets/dashed_border.dart';
import '../../../../shared/widgets/line_icon.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/scaled_text.dart';
import '../../../../shared/widgets/secondary_button.dart';
import '../../domain/page_processor.dart';
import '../crop/scanner_header.dart';
import 'import_messages.dart';
import 'import_refusals.dart';
import 'import_result.dart';
import 'import_view_model.dart';
import 'reading_grid.dart';

/// Abre o seletor de [source], lê as fotos e fecha devolvendo um
/// [ImportResult], ou `null` se a pessoa desistiu:
///
/// ```dart
/// final source = await showPhotoSourceSheet(context);
/// if (source == null || !context.mounted) return;
/// final result = await Navigator.of(context).push<ImportResult>(
///   MaterialPageRoute(
///     builder: (_) => ImportScreen(
///       picker: picker,
///       processor: processor,
///       source: source,
///       pageCount: session.pages.length,
///     ),
///   ),
/// );
/// ```
class ImportScreen extends StatelessWidget {
  const ImportScreen({
    super.key,
    required this.picker,
    required this.processor,
    required this.source,
    this.pageCount = 0,
  });

  final PhotoPicker picker;
  final PageProcessor processor;
  final PhotoSource source;

  /// Quantas páginas a sessão já tem.
  final int pageCount;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) => ImportViewModel(
      picker: picker,
      processor: processor,
      pageCount: pageCount,
    ),
    child: _ImportView(source: source),
  );
}

class _ImportView extends StatefulWidget {
  const _ImportView({required this.source});

  final PhotoSource source;

  @override
  State<_ImportView> createState() => _ImportViewState();
}

class _ImportViewState extends State<_ImportView> {
  late final ImportViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = context.read<ImportViewModel>()..addListener(_close);
    // Depois do primeiro quadro, para a tela poder fechar na resposta.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _viewModel.run(widget.source);
    });
  }

  @override
  void dispose() {
    _viewModel.removeListener(_close);
    super.dispose();
  }

  void _close() {
    if (_viewModel.state is! ImportDone || !mounted) return;
    // Se a tela já está saindo, o resultado fica no ViewModel, que apaga as
    // cópias.
    if (ModalRoute.of(context)?.isCurrent ?? false) {
      Navigator.of(context).pop(_viewModel.takeResult());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<ImportViewModel>().state;
    return Scaffold(
      body: Column(
        children: [
          ScannerHeader(title: l10n.scannerImportTitle),
          Expanded(child: _content(l10n, state)),
          ?_action(l10n, state),
        ],
      ),
    );
  }

  Widget? _action(AppLocalizations l10n, ImportState state) => switch (state) {
    ImportReading() => ActionArea(
      child: PrimaryButton(label: l10n.scannerImportExport, onPressed: null),
    ),
    ImportNothing() => ActionArea(
      child: PrimaryButton(
        label: l10n.scannerImportTakePhoto,
        onPressed: _viewModel.takePhotoInstead,
      ),
    ),
    ImportFailed() => ActionArea(
      child: PrimaryButton(
        label: l10n.scannerImportRetry,
        onPressed: _viewModel.retry,
      ),
    ),
    ImportPicking() || ImportDone() => null,
  };

  Widget _content(AppLocalizations l10n, ImportState state) {
    switch (state) {
      case ImportPicking(:final copied):
        if (copied == null) return const SizedBox.expand();
        return ListView(
          padding: const EdgeInsets.all(AppSizes.screenMargin),
          children: [
            Semantics(
              liveRegion: true,
              child: Text(l10n.scannerImportCopying, style: AppText.bodyStrong),
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(value: copied),
          ],
        );
      case ImportReading(:final count):
        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.screenMargin,
                16,
                AppSizes.screenMargin,
                0,
              ),
              sliver: SliverList.list(
                children: [
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      l10n.scannerImportReading(count),
                      style: AppText.bodyStrong,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.scannerImportReadingNote,
                    style: AppText.support.copyWith(
                      color: context.colors.secondary,
                    ),
                  ),
                ],
              ),
            ),
            ReadingGrid(count: count),
          ],
        );
      case ImportNothing(:final refusals, :final remainingAtLimit):
        return ListView(
          padding: const EdgeInsets.only(bottom: AppSizes.screenMargin),
          children: [
            if (refusals.isNotEmpty)
              ImportRefusals(refusals: refusals, othersStayed: false),
            _Nothing(
              title: l10n.scannerImportNoneTitle,
              message: remainingAtLimit != null
                  ? importOverLimitMessage(l10n, remainingAtLimit)
                  : l10n.scannerImportNoneMessage,
            ),
            for (final (label, source) in [
              (l10n.scannerImportOtherGallery, PhotoSource.gallery),
              (l10n.scannerImportOtherFiles, PhotoSource.files),
            ])
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.screenMargin,
                  12,
                  AppSizes.screenMargin,
                  0,
                ),
                child: SecondaryButton(
                  label: label,
                  onPressed: () => _viewModel.run(source),
                ),
              ),
          ],
        );
      case ImportFailed(:final failure):
        return ListView(
          children: [Notice.error(importFailureMessage(l10n, failure))],
        );
      case ImportDone():
        return const SizedBox.expand();
    }
  }
}

/// "Nenhuma foto entrou", com a folha em pé do protótipo.
class _Nothing extends StatelessWidget {
  const _Nothing({required this.title, required this.message});

  final String title;
  final String message;

  static const _sheet = Size(92, 120);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.screenMargin,
        28,
        AppSizes.screenMargin,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox.fromSize(
            size: _sheet,
            child: CustomPaint(
              painter: DashedBorderPainter(colors.control),
              child: Center(
                child: LineIcon(
                  LineIcons.scanner,
                  size: AppSizes.largeIcon,
                  color: colors.secondary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 22),
          ScaledText(
            title,
            style: AppText.headline,
            maxScale: AppTextScale.large,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: AppText.support.copyWith(color: colors.secondary),
          ),
        ],
      ),
    );
  }
}
