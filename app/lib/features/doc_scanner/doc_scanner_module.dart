import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/module/tool_module.dart';
import '../../core/photos/photo_picker.dart';
import '../../core/sharing/exported_files.dart';
import '../../core/sharing/file_sharer.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/theme/motion.dart';
import '../../shared/theme/tokens.dart';
import '../../shared/widgets/line_icon.dart';
import '../../shared/widgets/notice.dart';
import '../../shared/widgets/secondary_button.dart';
import 'domain/document_camera.dart';
import 'domain/page_processor.dart';
import 'domain/scan_export.dart';
import 'presentation/crop/crop_screen.dart';
import 'presentation/import/import_messages.dart';
import 'presentation/import/import_refusals.dart';
import 'presentation/import/import_result.dart';
import 'presentation/import/import_screen.dart';
import 'presentation/import/photo_source_sheet.dart';
import 'presentation/review/review_screen.dart';
import 'presentation/review/review_view_model.dart';
import 'presentation/review/scanner_icons.dart';

/// O digitalizador de documentos. As implementações são montadas em `app/`.
class DocScannerModule extends ToolModule {
  DocScannerModule({
    required this._camera,
    required this._processor,
    required this._newExporter,
    required this._picker,
    required this._sharer,
    required this._files,
    required this._openSettings,
    required this._cleanUp,
    required this._resume,
  });

  static const moduleId = 'scanner';

  static const _cameraPath = '/$moduleId/camera';
  static const _photosPath = '/$moduleId/photos';

  final DocumentCamera _camera;
  final PageProcessor _processor;

  /// Uma instância por fluxo aberto.
  final ScanExporter Function() _newExporter;
  final PhotoPicker _picker;
  final FileSharer _sharer;

  /// Onde o arquivo gerado é descartado. Tem de ser a pasta em que é gravado.
  final ExportedFiles _files;
  final VoidCallback _openSettings;
  final Future<void> Function() _cleanUp;
  final Future<void> Function() _resume;

  @override
  String get id => moduleId;

  @override
  String name(BuildContext context) => AppLocalizations.of(context).toolScanner;

  @override
  String category(BuildContext context) =>
      AppLocalizations.of(context).scannerCategory;

  @override
  String description(BuildContext context) =>
      AppLocalizations.of(context).scannerDescription;

  @override
  ToolIcon get icon => LineIcons.scanner;

  @override
  Color plateColor(BuildContext context) => context.colors.scannerPlate;

  @override
  List<ToolShortcut> get shortcuts => [
    ToolShortcut(
      path: _cameraPath,
      label: (context) => AppLocalizations.of(context).scannerShortcutCamera,
      // O título da tela, como nos protótipos (`data-titulo`).
      title: (context) => AppLocalizations.of(context).scannerTitle,
      semanticLabel: (context) =>
          AppLocalizations.of(context).scannerShortcutCameraLabel,
      icon: cameraIcon,
      // `data-atalho-minimo="60"` nos protótipos.
      minWidth: 60,
    ),
    ToolShortcut(
      path: _photosPath,
      label: (context) => AppLocalizations.of(context).scannerShortcutPhotos,
      title: (context) => AppLocalizations.of(context).scannerTitle,
      semanticLabel: (context) =>
          AppLocalizations.of(context).scannerShortcutPhotosLabel,
      icon: photosIcon,
      minWidth: 60,
    ),
  ];

  @override
  Future<void> cleanUpAtStartup() => _cleanUp();

  @override
  Future<void> onResume() => _resume();

  @override
  List<RouteBase> get routes => [
    // A entrada sozinha não pede a câmera: abre sem páginas.
    GoRoute(path: path, builder: (context, state) => _ScannerFlow(this)),
    GoRoute(
      path: _cameraPath,
      builder: (context, state) => _ScannerFlow(this, startWithCamera: true),
    ),
    GoRoute(
      path: _photosPath,
      builder: (context, state) => _ScannerFlow(this, startWithPhotos: true),
    ),
  ];
}

/// Uma digitalização: liga a revisão à importação e ao ajuste dos cantos.
class _ScannerFlow extends StatefulWidget {
  const _ScannerFlow(
    this.module, {
    this.startWithCamera = false,
    this.startWithPhotos = false,
  });

  final DocScannerModule module;
  final bool startWithCamera;
  final bool startWithPhotos;

  @override
  State<_ScannerFlow> createState() => _ScannerFlowState();
}

class _ScannerFlowState extends State<_ScannerFlow> {
  late final ScanExporter _exporter = widget.module._newExporter();

  DocScannerModule get _module => widget.module;

  @override
  Widget build(BuildContext context) => ScannerReviewScreen(
    camera: _module._camera,
    processor: _module._processor,
    exporter: _exporter,
    sharer: _module._sharer,
    files: _module._files,
    startWithCamera: widget.startWithCamera,
    startWithPhotos: widget.startWithPhotos,
    onAddPhotos: _addPhotos,
    onAdjustCorners: _adjustCorners,
    onOpenSettings: _module._openSettings,
  );

  /// Folha de origem, importação e o que ficou de fora. [context] é o da tela
  /// de revisão.
  Future<List<ScanInput>?> _addPhotos(
    BuildContext context,
    ScanPhotoOrigin? origin,
  ) async {
    final pageCount = context.read<ScannerViewModel>().pages.length;
    final source = switch (origin) {
      ScanPhotoOrigin.gallery => PhotoSource.gallery,
      ScanPhotoOrigin.files => PhotoSource.files,
      null => await showPhotoSourceSheet(context),
    };
    if (source == null || !context.mounted) return const [];
    final result = await Navigator.of(context).push<ImportResult>(
      MaterialPageRoute(
        builder: (_) => ImportScreen(
          picker: _module._picker,
          processor: _module._processor,
          source: source,
          pageCount: pageCount,
        ),
      ),
    );
    if (result == null) return const [];
    // O filtro de cada foto é posto pela revisão, pela mesma regra de
    // `ImportedPhoto.filter`.
    final inputs = [for (final photo in result.photos) photo.input];
    // Com "fotografar", as recusas já foram vistas na própria importação.
    if (!context.mounted) {
      await _module._processor.discard([for (final i in inputs) i.path]);
      return const [];
    }
    if (result.takePhoto) return null;
    if (result.refusals.isNotEmpty || result.remainingAtLimit != null) {
      // Sem esperar: as páginas aceitas entram já e aparecem atrás do painel,
      // que fala delas.
      unawaited(_showLeftOut(context, result, pageCount + inputs.length));
    }
    return inputs;
  }

  /// As fotos que não entraram, num painel até o "Entendi".
  Future<void> _showLeftOut(
    BuildContext context,
    ImportResult result,
    int kept,
  ) {
    final colors = context.colors;
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: colors.background,
      sheetAnimationStyle: reduceMotionOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (context) => _LeftOut(result: result, othersStayed: kept > 0),
    );
  }

  Future<ScanPage?> _adjustCorners(BuildContext context, ScanPage page) =>
      Navigator.of(context).push<ScanPage>(
        MaterialPageRoute(
          builder: (_) => CropScreen(processor: _module._processor, page: page),
        ),
      );
}

class _LeftOut extends StatelessWidget {
  const _LeftOut({required this.result, required this.othersStayed});

  final ImportResult result;
  final bool othersStayed;

  /// O segundo toque de um toque duplo não pode fechar a tela de baixo.
  void _close(BuildContext context) {
    if (ModalRoute.of(context)?.isCurrent ?? false) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        top: 16,
        bottom: MediaQuery.paddingOf(context).bottom + 8,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (result.refusals.isNotEmpty)
            ImportRefusals(
              refusals: result.refusals,
              othersStayed: othersStayed,
              onDismiss: () => _close(context),
            ),
          if (result.remainingAtLimit case final remaining?) ...[
            Notice.error(importOverLimitMessage(l10n, remaining)),
            Padding(
              padding: const EdgeInsets.all(AppSizes.screenMargin),
              child: SecondaryButton(
                label: l10n.scannerImportDismiss,
                onPressed: () => _close(context),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
