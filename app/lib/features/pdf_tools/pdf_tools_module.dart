import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/module/tool_module.dart';
import '../../core/sharing/exported_files.dart';
import '../../core/sharing/file_sharer.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/theme/tokens.dart';
import '../../shared/widgets/line_icon.dart';
import 'domain/image_pdf_builder.dart';
import 'domain/image_thumbnailer.dart';
import 'domain/pdf_file_picker.dart';
import 'domain/pdf_reader.dart';
import 'domain/pdf_writer.dart';
import 'presentation/images/images_icons.dart';
import 'presentation/images/images_screen.dart';
import 'presentation/merge/merge_icons.dart';
import 'presentation/merge/merge_screen.dart';
import 'presentation/organize/organize_screen.dart';
import 'presentation/split/split_screen.dart';

/// A ferramenta de PDF. As implementações são montadas em `app/`.
class PdfToolsModule extends ToolModule {
  PdfToolsModule({
    required this._picker,
    required this._reader,
    required this._writer,
    required this._builder,
    required this._thumbnailer,
    required this._sharer,
    required this._files,
    required this._cleanUp,
    required this._resume,
  });

  static const moduleId = 'pdf';

  static const _merge = '/$moduleId/merge';
  static const _split = '/$moduleId/split';
  static const _organize = '/$moduleId/organize';
  static const _images = '/$moduleId/images';

  /// `docs/design/icones/dividir.svg`.
  static const _splitIcon = ToolIcon([
    IconPath(
      'M12 4v4.8c0 3-6 3.8-6 6.7V20M12 8.8c0 3 6 3.8 6 6.7V20'
      'M3.5 17.5L6 20l2.5-2.5M15.5 17.5L18 20l2.5-2.5',
    ),
  ]);

  /// `docs/design/icones/organizar.svg`.
  static const _organizeIcon = ToolIcon([
    IconRect(3, 9, 7.5, 11, 2),
    IconRect(13.5, 9, 7.5, 11, 2),
    IconPath('M6.8 5.6c2.6-2.4 7.8-2.4 10.4 0M14.7 6.2l2.5-.6.3-2.5'),
  ]);

  final PdfFilePicker _picker;
  final PdfReader _reader;
  final PdfWriter _writer;
  final ImagePdfBuilder _builder;
  final ImageThumbnailer _thumbnailer;
  final FileSharer _sharer;

  /// Onde o PDF gerado é descartado. Tem de ser a pasta em que ele é gravado.
  final ExportedFiles _files;
  final Future<void> Function() _cleanUp;
  final Future<void> Function() _resume;

  @override
  String get id => moduleId;

  @override
  String name(BuildContext context) => AppLocalizations.of(context).toolPdf;

  @override
  String category(BuildContext context) =>
      AppLocalizations.of(context).pdfCategory;

  @override
  String description(BuildContext context) =>
      AppLocalizations.of(context).pdfDescription;

  @override
  ToolIcon get icon => LineIcons.pdf;

  @override
  Color plateColor(BuildContext context) => context.colors.pdfPlate;

  @override
  List<ToolShortcut> get shortcuts => [
    ToolShortcut(
      path: _merge,
      label: (context) => AppLocalizations.of(context).pdfShortcutMerge,
      title: (context) => AppLocalizations.of(context).pdfMergeTitle,
      icon: mergeIcon,
    ),
    ToolShortcut(
      path: _split,
      label: (context) => AppLocalizations.of(context).pdfShortcutSplit,
      title: (context) => AppLocalizations.of(context).pdfSplitTitle,
      icon: _splitIcon,
    ),
    ToolShortcut(
      path: _organize,
      label: (context) => AppLocalizations.of(context).pdfShortcutOrganize,
      title: (context) => AppLocalizations.of(context).pdfOrganizeTitle,
      icon: _organizeIcon,
      // O nome mais longo da placa (identidade.md, fonte ampliada).
      minWidth: 72,
    ),
    ToolShortcut(
      path: _images,
      label: (context) => AppLocalizations.of(context).pdfShortcutImages,
      title: (context) => AppLocalizations.of(context).pdfImagesTitle,
      icon: imagesIcon,
    ),
  ];

  @override
  Future<void> cleanUpAtStartup() => _cleanUp();

  @override
  Future<void> onResume() => _resume();

  @override
  List<RouteBase> get routes => [
    // A placa abre pelos atalhos; a entrada sozinha leva à primeira função.
    GoRoute(path: path, redirect: (context, state) => _merge),
    GoRoute(
      path: _merge,
      builder: (context, state) => MergeScreen(
        picker: _picker,
        reader: _reader,
        writer: _writer,
        sharer: _sharer,
        files: _files,
      ),
    ),
    GoRoute(
      path: _split,
      builder: (context, state) => SplitScreen(
        picker: _picker,
        reader: _reader,
        writer: _writer,
        sharer: _sharer,
        files: _files,
      ),
    ),
    GoRoute(
      path: _organize,
      builder: (context, state) => OrganizeScreen(
        picker: _picker,
        reader: _reader,
        writer: _writer,
        sharer: _sharer,
        files: _files,
      ),
    ),
    GoRoute(
      path: _images,
      builder: (context, state) => ImagesScreen(
        picker: _picker,
        builder: _builder,
        sharer: _sharer,
        files: _files,
        thumbnailer: _thumbnailer,
      ),
    ),
  ];
}
