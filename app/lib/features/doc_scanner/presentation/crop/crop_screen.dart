import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/motion.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/action_area.dart';
import '../../../../shared/widgets/flex_slot_column.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/privacy_cover.dart';
import '../../../../shared/widgets/secondary_button.dart';
import '../../domain/page_processor.dart';
import 'crop_editor.dart';
import 'crop_messages.dart';
import 'crop_view_model.dart';
import 'scanner_header.dart';

/// Ajustar os cantos de [page]. A rota devolve a página com o novo recorte, ou
/// `null` se a pessoa voltou sem usar:
///
/// ```dart
/// final adjusted = await Navigator.of(context).push<ScanPage>(
///   MaterialPageRoute(
///     builder: (_) => CropScreen(processor: processor, page: page),
///   ),
/// );
/// ```
class CropScreen extends StatelessWidget {
  const CropScreen({
    super.key,
    required this.processor,
    required this.page,
    this.decode = decodePhoto,
  });

  final PageProcessor processor;
  final ScanPage page;
  final PhotoDecoder decode;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) =>
        CropViewModel(processor: processor, page: page, decode: decode)..load(),
    child: const _CropView(),
  );
}

class _CropView extends StatefulWidget {
  const _CropView();

  @override
  State<_CropView> createState() => _CropViewState();
}

class _CropViewState extends State<_CropView> {
  /// Abaixo disto, ou com fonte grande, a ação rola junto com o resto.
  static const _minHeightForFixedAction = 520.0;

  /// A menor área da foto.
  static const _minPhotoHeight = 260.0;

  final _scroll = ScrollController();
  final _photoKey = GlobalKey();
  final _errorKey = GlobalKey();

  /// Com o dedo numa alça, a área da foto não muda de tamanho.
  double? _frozenHeight;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _announce(String message) => SemanticsService.sendAnnouncement(
    View.of(context),
    message,
    Directionality.of(context),
  );

  void _dragStart() {
    final box = _photoKey.currentContext!.findRenderObject()! as RenderBox;
    setState(() => _frozenHeight = box.size.height);
  }

  /// Só ao soltar: rolar durante o arrasto tiraria a alça de baixo do dedo.
  void _dragEnd() {
    setState(() => _frozenHeight = null);
    final problem = context.read<CropViewModel>().problem;
    if (problem == null) return;
    _announce(cornerProblemMessage(AppLocalizations.of(context), problem));
    _showError();
  }

  void _showError() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final error = _errorKey.currentContext;
      if (!mounted || error == null || !_scroll.hasClients) return;
      _scroll.position.ensureVisible(
        error.findRenderObject()!,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        duration: reduceMotionOf(context) ? Duration.zero : AppMotion.barMarker,
      );
    });
  }

  void _step(
    ScanCorner corner,
    double dx,
    double dy, {
    required bool announcePosition,
  }) {
    final viewModel = context.read<CropViewModel>();
    viewModel.moveCorner(corner, viewModel.nudged(corner, dx, dy));
    final l10n = AppLocalizations.of(context);
    final problem = viewModel.problem;
    if (problem != null) {
      _announce(cornerProblemMessage(l10n, problem));
      _showError();
    } else if (announcePosition) {
      _announce(
        '${cornerName(l10n, corner)}, '
        '${cornerPosition(l10n, viewModel[corner])}',
      );
    }
  }

  void _reset() {
    context.read<CropViewModel>().reset();
    _announce(AppLocalizations.of(context).scannerCropResetDone);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final viewModel = context.watch<CropViewModel>();
    final ready = viewModel.photo is CropReady;
    final action = ActionArea(
      child: PrimaryButton(
        label: l10n.scannerCropUse,
        onPressed: viewModel.result == null
            ? null
            : () => Navigator.of(context).pop(viewModel.result),
      ),
    );
    return PrivacyCover(
      active: true,
      child: Scaffold(
        body: Column(
          children: [
            ScannerHeader(title: l10n.scannerCropTitle),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final fixed =
                      AppTextScale.of(context) < AppTextScale.singleColumn &&
                      constraints.maxHeight >= _minHeightForFixedAction;
                  return Column(
                    children: [
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, visible) => SingleChildScrollView(
                            controller: _scroll,
                            child: _content(
                              context,
                              viewModel,
                              visible.maxHeight,
                              fixed || !ready ? null : action,
                            ),
                          ),
                        ),
                      ),
                      if (fixed || !ready) action,
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    CropViewModel viewModel,
    double viewport,
    Widget? action,
  ) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    switch (viewModel.photo) {
      case CropLoading():
        return Padding(
          padding: const EdgeInsets.all(AppSizes.screenMargin),
          child: Semantics(
            liveRegion: true,
            child: Text(l10n.scannerCropLoading, textAlign: TextAlign.center),
          ),
        );
      case CropFailed(:final failure):
        return Column(
          children: [
            Notice.error(cropFailureMessage(l10n, failure)),
            Padding(
              padding: const EdgeInsets.all(AppSizes.screenMargin),
              child: SecondaryButton(
                label: l10n.scannerCropRetry,
                onPressed: viewModel.load,
              ),
            ),
          ],
        );
      case CropReady(:final image):
        final problem = viewModel.problem;
        final scaled =
            _minPhotoHeight *
            AppTextScale.of(context).clamp(1.0, 1.3).toDouble();
        return FlexSlotColumn(
          viewport: viewport,
          slot: 0,
          slotMin: _frozenHeight ?? scaled,
          slotMax: _frozenHeight ?? double.infinity,
          children: [
            KeyedSubtree(
              key: _photoKey,
              child: CropEditor(
                image: image,
                points: viewModel.points,
                invalid: problem != null,
                onMove: viewModel.moveCorner,
                onDragStart: _dragStart,
                onDragEnd: _dragEnd,
                onStep: _step,
              ),
            ),
            if (problem != null)
              KeyedSubtree(
                key: _errorKey,
                // Anunciado ao soltar, não a cada movimento.
                child: Notice.error(
                  cornerProblemMessage(l10n, problem),
                  tight: true,
                  live: false,
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.screenMargin,
                8,
                AppSizes.screenMargin,
                0,
              ),
              child: Text(
                l10n.scannerCropHint,
                style: AppText.support.copyWith(color: colors.secondary),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.screenMargin,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: viewModel.canReset ? _reset : null,
                  child: Text(l10n.scannerCropReset),
                ),
              ),
            ),
            ?action,
          ],
        );
    }
  }
}
