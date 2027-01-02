import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/sharing/exported_files.dart';
import '../../../../core/sharing/file_sharer.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/action_area.dart';
import '../../../../shared/widgets/confirm_sheet.dart';
import '../../../../shared/widgets/line_icon.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/privacy_cover.dart';
import '../../../../shared/widgets/secondary_button.dart';
import '../../domain/document_camera.dart';
import '../../domain/page_processor.dart';
import '../../domain/scan_export.dart';
import 'camera_problem.dart';
import 'export_screen.dart';
import 'page_screen.dart';
import 'review_grid.dart';
import 'review_state.dart';
import 'review_view_model.dart';
import 'scanner_icons.dart';
import 'scanner_messages.dart';
import 'scanner_widgets.dart';

/// De onde vêm as fotos já tiradas.
enum ScanPhotoOrigin { gallery, files }

/// Escolhe fotos e as entrega como arquivos de trabalho, já passadas pelo
/// processador, com a lista vazia quando a pessoa desiste, ou `null` se ela
/// preferiu fotografar. Sem [origin], quem atende pergunta de onde elas vêm.
typedef AddScanPhotos = Future<List<ScanInput>?> Function(
  BuildContext context,
  ScanPhotoOrigin? origin,
);

/// Mostra a tela de cantos e devolve a página ajustada, ou `null` se a pessoa
/// voltou sem usar o recorte.
typedef AdjustScanCorners = Future<ScanPage?> Function(
  BuildContext context,
  ScanPage page,
);

/// Revisar as páginas digitalizadas, filtrar, ordenar e exportar.
class ScannerReviewScreen extends StatelessWidget {
  const ScannerReviewScreen({
    super.key,
    required this.camera,
    required this.processor,
    required this.exporter,
    required this.sharer,
    required this.files,
    this.startWithCamera = false,
    this.startWithPhotos = false,
    this.initialPhotos,
    this.onAddPhotos,
    this.onAdjustCorners,
    this.onOpenSettings,
    this.sizeOf = readScanFileSize,
    this.now = DateTime.now,
  });

  final DocumentCamera camera;
  final PageProcessor processor;
  final ScanExporter exporter;
  final FileSharer sharer;

  /// Onde os arquivos gerados são descartados.
  final ExportedFiles files;

  /// Pelo atalho Câmera: abre a câmera ao entrar.
  final bool startWithCamera;

  /// Pelo atalho Fotos: chama [onAddPhotos] ao entrar. Desistir sai da tela.
  final bool startWithPhotos;

  /// Fotos já escolhidas antes de abrir a tela.
  final List<ScanInput>? initialPhotos;

  /// Sem valor, os botões de fotos já tiradas não aparecem.
  final AddScanPhotos? onAddPhotos;

  /// Sem valor, o ajuste de cantos não aparece.
  final AdjustScanCorners? onAdjustCorners;

  /// Abre os Ajustes do iPhone na página do app. Sem valor, o botão não aparece.
  final VoidCallback? onOpenSettings;

  final ScanFileSizeReader sizeOf;
  final DateTime Function() now;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ScannerViewModel(
        camera: camera,
        processor: processor,
        exporter: exporter,
        sharer: sharer,
        files: files,
        sizeOf: sizeOf,
        now: now,
        initialPhotos: initialPhotos,
      ),
      child: _Review(screen: this),
    );
  }
}

class _Review extends StatefulWidget {
  const _Review({required this.screen});

  final ScannerReviewScreen screen;

  @override
  State<_Review> createState() => _ReviewState();
}

class _ReviewState extends State<_Review> implements ReviewPageActions {
  late final ScannerViewModel _viewModel;
  final _scroll = ScrollController();
  final _viewport = GlobalKey();

  /// Um toque duplo não abre duas telas nem duas perguntas.
  bool _opening = false;

  EdgeDraggingAutoScroller? _autoScroller;
  Rect? _dragArea;

  @override
  void initState() {
    super.initState();
    _viewModel = context.read<ScannerViewModel>();
    WidgetsBinding.instance.addPostFrameCallback((_) => _enter());
  }

  @override
  void dispose() {
    dragEnded();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _enter() async {
    if (!mounted) return;
    if (widget.screen.initialPhotos != null) {
      await _viewModel.addInitialPhotos();
    } else if (widget.screen.startWithCamera ||
        (widget.screen.startWithPhotos && widget.screen.onAddPhotos != null)) {
      final outcome = widget.screen.startWithCamera
          ? await _viewModel.addFromCamera(onEntry: true)
          : await _photos(null);
      // Desistir da primeira captura ou escolha volta ao menu, sem aviso.
      if (outcome != AddOutcome.gaveUp || !mounted) return;
      final navigator = Navigator.of(context);
      if (ModalRoute.of(context)!.isCurrent && navigator.canPop()) {
        navigator.pop();
      }
    }
  }

  Future<AddOutcome> _camera() => _add(_viewModel.addFromCamera);

  Future<AddOutcome> _photos(ScanPhotoOrigin? origin) => _add(
    () =>
        _viewModel.addPhotos(() => widget.screen.onAddPhotos!(context, origin)),
  );

  Future<AddOutcome> _add(Future<AddOutcome> Function() add) async {
    final outcome = await add();
    if (!mounted || outcome == AddOutcome.ignored) return outcome;
    final l10n = AppLocalizations.of(context);
    final messages = _noticeMessages(l10n, _viewModel.notice);
    final spoken = [
      ..._refusalMessages(l10n),
      for (final message in messages) message.text,
    ];
    if (spoken.isNotEmpty) {
      announce(context, spoken.join(' '));
    } else if (outcome == AddOutcome.added) {
      announce(context, l10n.scannerPageCount(_viewModel.pages.length));
    }
    return outcome;
  }

  /// O título e um motivo por foto que não entrou.
  List<String> _refusalMessages(AppLocalizations l10n) {
    final refusals = _viewModel.refusals;
    if (refusals.isEmpty) return const [];
    return [
      _viewModel.noneEntered
          ? l10n.scannerAllRefused(refusals.length)
          : l10n.scannerRefused(refusals.length),
      for (final refusal in refusals) refusalMessage(l10n, refusal),
    ];
  }

  /// Os avisos, com os que são de erro marcados.
  List<({String text, bool error})> _noticeMessages(
    AppLocalizations l10n,
    ReviewNotice notice,
  ) => [
    if (notice.failure case final failure?)
      (text: addFailureMessage(l10n, failure), error: true),
    if (notice.leftOut > 0)
      (
        text: l10n.scannerOverLimit(ScanSession.maxPages, notice.leftOut),
        error: true,
      ),
    if (notice.added > 0)
      (
        text: notice.filtered
            ? l10n.scannerAddedFiltered(
                notice.added,
                filterName(l10n, scannerInitialFilter),
              )
            : l10n.scannerAdded(notice.added),
        error: false,
      ),
    if (notice.deleted case final number?)
      (text: l10n.scannerDeleted(number), error: false),
  ];

  Future<void> _push(Widget child) async {
    if (_opening) return;
    _opening = true;
    final route = MaterialPageRoute<void>(
      builder: (_) =>
          ChangeNotifierProvider.value(value: _viewModel, child: child),
    );
    try {
      await Navigator.of(context).push(route);
    } finally {
      _opening = false;
    }
  }

  @override
  void open(int id) {
    if (_viewModel.session.pageById(id) == null) return;
    unawaited(
      _push(
        ScannerPageScreen(
          pageId: id,
          onAdjustCorners: widget.screen.onAdjustCorners,
        ),
      ),
    );
  }

  @override
  void move(int id, int to) {
    if (!_viewModel.move(id, to)) return;
    final l10n = AppLocalizations.of(context);
    announce(context, l10n.scannerMoved(to + 1, _viewModel.pages.length));
  }

  @override
  void rotate(int id) {
    if (!_viewModel.rotate(id)) return;
    final degrees = _viewModel.session.pageById(id)!.degrees;
    final l10n = AppLocalizations.of(context);
    announce(context, l10n.scannerRotatedDegrees(degrees));
  }

  @override
  void delete(int id) {
    final number = _viewModel.delete(id);
    if (number == null) return;
    final l10n = AppLocalizations.of(context);
    announce(context, l10n.scannerDeleted(number));
  }

  void _adjust(int id) => unawaited(
    _viewModel.adjustCorners(
      id,
      (page) => widget.screen.onAdjustCorners!(context, page),
    ),
  );

  void _undo() {
    _viewModel.undo();
    announce(context, AppLocalizations.of(context).scannerUndone);
  }

  @override
  void dragStarted(BuildContext page) {
    final box = _viewport.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    _dragArea = box.localToGlobal(Offset.zero) & box.size;
    _autoScroller = EdgeDraggingAutoScroller(
      Scrollable.of(page),
      velocityScalar: 30,
    );
  }

  @override
  void dragUpdated(Offset position) =>
      _autoScroller?.startAutoScrollIfNecessary(
        Rect.fromCircle(
          center: Offset(
            position.dx,
            position.dy.clamp(_dragArea!.top, _dragArea!.bottom),
          ),
          radius: 40,
        ),
      );

  @override
  void dragEnded() {
    _autoScroller?.stopAutoScroll();
    _autoScroller = null;
  }

  /// O iOS costuma encerrar o app quando a permissão da câmera muda, e as
  /// páginas não são guardadas: com elas na revisão, a pessoa é avisada antes.
  Future<void> _openSettings() async {
    final count = _viewModel.pages.length;
    if (count > 0) {
      if (_opening) return;
      _opening = true;
      final l10n = AppLocalizations.of(context);
      final open = await confirmDeletion(
        context,
        question: l10n.scannerSettingsQuestion,
        detail: l10n.scannerSettingsDetail(count),
        confirmLabel: l10n.scannerOpenSettings,
        keepLabel: l10n.scannerLeaveKeep,
      );
      _opening = false;
      if (!open || !mounted) return;
    }
    widget.screen.onOpenSettings!();
  }

  Future<void> _onBack() async {
    if (_viewModel.adding) return;
    if (_viewModel.cameraProblem != null && !_viewModel.problemOnEntry) {
      return _viewModel.dismissCameraProblem();
    }
    if (!_viewModel.needsExitConfirmation) return;
    if (_opening) return;
    _opening = true;
    final l10n = AppLocalizations.of(context);
    final leave = await confirmDeletion(
      context,
      question: l10n.scannerLeaveQuestion,
      detail: l10n.scannerLeaveDetail(_viewModel.pages.length),
      confirmLabel: l10n.scannerLeaveDiscard,
      keepLabel: l10n.scannerLeaveKeep,
    );
    _opening = false;
    if (leave && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ScannerViewModel>();
    final problem = viewModel.cameraProblem;
    final canPop =
        !viewModel.adding &&
        (problem == null || viewModel.problemOnEntry) &&
        !viewModel.needsExitConfirmation;
    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_onBack());
      },
      child: PrivacyCover(
        // As páginas não vão para a miniatura do iPhone.
        active: viewModel.pages.isNotEmpty,
        child: KeyedSubtree(
          key: _viewport,
          child: problem == null
              ? _pages(context, viewModel)
              : CameraProblemScreen(
                  failure: problem,
                  adding: viewModel.saving,
                  pageCount: viewModel.pages.length,
                  onAddPhotos: widget.screen.onAddPhotos == null
                      ? null
                      : (origin) => unawaited(_photos(origin)),
                  onOpenSettings: widget.screen.onOpenSettings == null
                      ? null
                      : () => unawaited(_openSettings()),
                ),
        ),
      ),
    );
  }

  Widget _pages(BuildContext context, ScannerViewModel viewModel) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final pages = viewModel.pages;
    final notice = viewModel.notice;
    final canAddPhotos = widget.screen.onAddPhotos != null;
    final notFound = [
      for (final (i, page) in pages.indexed)
        if (viewModel.needsAdjust(page)) i + 1,
    ];
    final refused = _refusalMessages(l10n);
    final allRefused = viewModel.noneEntered;
    final undo = _UndoButton(onPressed: viewModel.canUndo ? _undo : null);
    final notices = [
      if (refused.isNotEmpty)
        _Refused(
          title: refused.first,
          reasons: refused.sublist(1),
          onDismiss: pages.isEmpty ? null : viewModel.dismissRefusals,
        ),
      for (final message in _noticeMessages(l10n, notice))
        if (message.error)
          Notice.error(message.text, live: false)
        else
          Notice.neutral(message.text, info: true),
      if (notFound.isNotEmpty && widget.screen.onAdjustCorners != null)
        Notice.neutral(
          l10n.scannerNotFoundNotice(notFound.length, notFound.first),
          info: true,
        ),
    ];
    return ScannerBody(
      title: l10n.scannerTitle,
      controller: _scroll,
      action: ActionArea(child: _action(l10n, viewModel)),
      slivers: pages.isEmpty
          ? [
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ...notices,
                    ScannerEmpty(
                      icon: LineIcons.scanner,
                      title: allRefused
                          ? l10n.scannerNoPhotoTitle
                          : l10n.scannerEmptyTitle,
                      message: allRefused
                          ? l10n.scannerNoPhotoMessage
                          : viewModel.canUndo
                          ? l10n.scannerDeletedAllMessage
                          : l10n.scannerEmptyMessage,
                      child: viewModel.canUndo ? undo : null,
                    ),
                    if (canAddPhotos && !viewModel.saving)
                      Padding(
                        padding: scannerSide.copyWith(top: 8),
                        child: ScannerPair(
                          first: SecondaryButton(
                            label: allRefused
                                ? l10n.scannerOtherFromGallery
                                : l10n.scannerPhotosFromGallery,
                            onPressed: () => _photos(ScanPhotoOrigin.gallery),
                          ),
                          second: SecondaryButton(
                            label: allRefused
                                ? l10n.scannerOtherFromFiles
                                : l10n.scannerPhotosFromFiles,
                            onPressed: () => _photos(ScanPhotoOrigin.files),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ]
          : [
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: scannerSide.copyWith(top: 8),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        children: [
                          Text(
                            l10n.scannerPageCount(pages.length),
                            style: AppText.bodyStrong.copyWith(
                              color: colors.ink,
                            ),
                          ),
                          undo,
                        ],
                      ),
                    ),
                    Padding(
                      padding: scannerSide,
                      child: Text(
                        l10n.scannerReviewHint,
                        style: AppText.support.copyWith(
                          color: colors.secondary,
                        ),
                      ),
                    ),
                    ...notices,
                  ],
                ),
              ),
              ReviewGrid(
                pages: pages,
                needsAdjust: viewModel.needsAdjust,
                previews: viewModel.previews,
                actions: this,
                onAdjust: widget.screen.onAdjustCorners == null
                    ? null
                    : _adjust,
              ),
              SliverToBoxAdapter(child: _addButtons(l10n, viewModel)),
            ],
    );
  }

  Widget _addButtons(AppLocalizations l10n, ScannerViewModel viewModel) {
    final full = viewModel.session.remainingPages == 0;
    final enabled = !viewModel.saving && !full;
    final camera = IconOutlineButton(
      icon: cameraIcon,
      label: l10n.scannerCameraMore,
      onPressed: enabled ? _camera : null,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.screen.onAddPhotos == null)
          Padding(padding: scannerSide.copyWith(top: 8), child: camera)
        else
          Padding(
            padding: scannerSide.copyWith(top: 8),
            child: ScannerPair(
              first: camera,
              second: IconOutlineButton(
                icon: photosIcon,
                label: l10n.scannerAddPhotos,
                onPressed: enabled ? () => _photos(null) : null,
              ),
            ),
          ),
        if (full)
          Notice.neutral(
            l10n.scannerLimitReached(ScanSession.maxPages),
            info: true,
          ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _action(AppLocalizations l10n, ScannerViewModel viewModel) {
    if (viewModel.saving) {
      return PrimaryButton(
        label: l10n.scannerSavingPages,
        onPressed: null,
        busy: true,
      );
    }
    if (viewModel.pages.isEmpty) {
      return PrimaryButton(label: l10n.scannerTakePhoto, onPressed: _camera);
    }
    return PrimaryButton(
      label: l10n.scannerExport,
      onPressed: () async {
        if (_opening) return;
        await _push(const ScannerExportScreen());
      },
    );
  }
}

class _UndoButton extends StatelessWidget {
  const _UndoButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return TextButton.icon(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: colors.ink,
        disabledForegroundColor: colors.secondary,
        minimumSize: const Size.square(AppSizes.minTouch),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        textStyle: AppText.bodyStrong.copyWith(
          decoration: TextDecoration.underline,
        ),
      ),
      icon: LineIcon(
        undoIcon,
        color: onPressed == null ? colors.secondary : colors.ink,
        size: 20,
      ),
      label: Text(l10n.scannerUndo),
    );
  }
}

/// As fotos que não entraram, cada uma com o motivo. Fica até o "Entendi".
class _Refused extends StatelessWidget {
  const _Refused({
    required this.title,
    required this.reasons,
    required this.onDismiss,
  });

  final String title;
  final List<String> reasons;

  /// Sem valor, não há o que manter na tela e o botão não aparece.
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      margin: scannerSide.copyWith(top: 8, bottom: 6),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: colors.error, width: AppSizes.errorBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Notice.errorTitle(title, live: false),
          for (final reason in reasons)
            Text(reason, style: AppText.support.copyWith(color: colors.ink)),
          if (onDismiss != null)
            TextButton(
              onPressed: onDismiss,
              style: TextButton.styleFrom(
                foregroundColor: colors.ink,
                minimumSize: const Size.square(AppSizes.minTouch),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                textStyle: AppText.bodyStrong.copyWith(
                  decoration: TextDecoration.underline,
                ),
              ),
              child: Text(AppLocalizations.of(context).scannerDismiss),
            ),
        ],
      ),
    );
  }
}
