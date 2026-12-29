import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/migration.dart';
import '../../core/module/tool_module.dart';
import '../../core/result.dart';
import '../../core/sharing/exported_files.dart';
import '../../core/sharing/file_sharer.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/line_icon.dart';
import 'domain/history_preference.dart';
import 'domain/history_repository.dart';
import 'domain/logo_picker.dart';
import 'domain/qr_appearance_check.dart';
import 'domain/qr_encoder.dart';
import 'domain/qr_exporter.dart';
import 'domain/qr_readability_checker.dart';
import 'presentation/export/export_screen.dart';
import 'presentation/form/length_limit.dart';
import 'presentation/form/qr_form_screen.dart';
import 'presentation/form/qr_form_values.dart';
import 'presentation/form/qr_form_view_model.dart';
import 'presentation/history/history_changes.dart';
import 'presentation/history/history_screen.dart';
import 'presentation/history/history_section.dart';
import 'presentation/history/history_view_model.dart';
import 'presentation/preview/appearance_actions.dart';
import 'presentation/style/qr_style_screen.dart';

/// O que a tela de aparência recebe da de criação.
typedef _StyleRequest = ({
  QrStyleTarget target,
  QrStyle style,
  QrFormResult? result,
});

/// A ferramenta de QR Code. As implementações são montadas em `app/`.
class QrGeneratorModule extends ToolModule {
  QrGeneratorModule({
    required this._encoder,
    required this._exporter,
    required this._files,
    required this._checker,
    required this._appearance,
    required this._sharer,
    required this._picker,
    required this._history,
    required this._preference,
    required this.migrations,
    required this._cleanUp,
    required this._resume,
  });

  static const moduleId = 'qr';

  static const _form = '/$moduleId';
  static const _contact = '$_form/contact';
  static const _style = '$_form/style';
  static const _export = '$_form/export';

  /// Na rota vai só o tipo, nunca o conteúdo.
  static const _typeParameter = 'tipo';

  final QrEncoder _encoder;
  final QrExporter _exporter;
  final ExportedFiles _files;
  final QrReadabilityChecker _checker;
  final QrAppearanceCheck _appearance;
  final FileSharer _sharer;
  final LogoPicker _picker;
  final HistoryRepository _history;
  final HistoryPreference _preference;
  final Future<void> Function() _cleanUp;
  final Future<void> Function() _resume;
  final _changes = HistoryChanges();

  @override
  final List<Migration> migrations;

  @override
  String get id => moduleId;

  @override
  String name(BuildContext context) => AppLocalizations.of(context).toolQrCode;

  @override
  String category(BuildContext context) =>
      AppLocalizations.of(context).qrCategory;

  @override
  String description(BuildContext context) =>
      AppLocalizations.of(context).qrDescription;

  @override
  ToolIcon get icon => LineIcons.qrCode;

  @override
  String get contactPath => _contact;

  @override
  List<ToolShortcut> get shortcuts => [
    for (final type in QrFormType.values)
      ToolShortcut(
        path: '$_form?$_typeParameter=${type.name}',
        label: (context) {
          final l10n = AppLocalizations.of(context);
          return switch (type) {
            QrFormType.wifi => l10n.qrTypeWifi,
            QrFormType.link => l10n.qrTypeLink,
            QrFormType.text => l10n.qrTypeText,
            QrFormType.contact => l10n.qrTypeContact,
          };
        },
        icon: switch (type) {
          QrFormType.wifi => LineIcons.wifi,
          QrFormType.link => LineIcons.link,
          QrFormType.text => LineIcons.text,
          QrFormType.contact => LineIcons.contact,
        },
      ),
  ];

  @override
  Future<void> cleanUpAtStartup() => _cleanUp();

  @override
  Future<void> onResume() => _resume();

  @override
  WidgetBuilder get historyBuilder =>
      (context) => QrHistoryScreen(
        repository: _history,
        preference: _preference,
        encoder: _encoder,
        changes: _changes,
        onCreate: (context) => context.push<void>(_form),
        onOpen: (context, reopen) => context.push<void>(_form, extra: reopen),
      );

  @override
  WidgetBuilder get historySectionBuilder =>
      (context) => HistorySection(
        repository: _history,
        preference: _preference,
        changes: _changes,
      );

  @override
  List<RouteBase> get routes => [
    GoRoute(path: _form, builder: _buildForm),
    GoRoute(
      path: _contact,
      builder: (context, state) {
        final extra = state.extra;
        final data = extra is ContactData ? extra : const ContactData();
        return _formScreen(
          context,
          values: QrFormValues.contact(
            name: _field(data.name),
            phone: _field(data.phone),
            email: _field(data.email),
          ),
        );
      },
    ),
    GoRoute(
      path: _style,
      // Sem o pedido da tela de criação não há o que mostrar.
      redirect: (context, state) => state.extra is _StyleRequest ? null : _form,
      builder: (context, state) {
        final request = state.extra! as _StyleRequest;
        return QrStyleScreen(
          target: request.target,
          style: request.style,
          matrix: request.result?.matrix,
          sensitive: switch (request.result) {
            final result? => isSensitive(result.content),
            null => false,
          },
          encoder: _encoder,
          picker: _picker,
        );
      },
    ),
    GoRoute(
      path: _export,
      redirect: (context, state) => state.extra is QrFormResult ? null : _form,
      builder: (context, state) {
        final data = state.extra! as QrFormResult;
        return ExportScreen(
          data: data,
          exporter: _exporter,
          checker: _checker,
          appearance: _appearance,
          sharer: _sharer,
          files: _files,
          onExported: () => _save(data),
        );
      },
    ),
  ];

  Widget _buildForm(BuildContext context, GoRouterState state) {
    final extra = state.extra;
    if (extra is HistoryReopen) {
      return _formScreen(
        context,
        values: QrFormValues.fromHistory(extra.entry.content),
        style: extra.entry.style,
        logoMissing: extra.logoFailed,
      );
    }
    final type = QrFormType.values
        .asNameMap()[state.uri.queryParameters[_typeParameter]];
    return _formScreen(
      context,
      values: QrFormValues(type: type ?? QrFormType.wifi),
    );
  }

  Widget _formScreen(
    BuildContext context, {
    required QrFormValues values,
    QrStyle style = const QrStyle(),
    bool logoMissing = false,
  }) => QrFormScreen(
    encoder: _encoder,
    check: _appearance,
    initialValues: values,
    initialStyle: style,
    logoMissing: logoMissing,
    onExport: (result) => context.push<void>(_export, extra: result),
    onCustomize: (target, style, result) => context.push<QrStyle>(
      _style,
      extra: (target: target, style: style, result: result),
    ),
  );

  /// Revalida o que chegou de fora: o mesmo limite dos campos, e sem quebras de
  /// linha nem outros controles em campos de uma linha só.
  static String _field(String value) => const LengthLimit()
      .formatEditUpdate(
        TextEditingValue.empty,
        TextEditingValue(
          text: value.replaceAll(RegExp(r'\p{Cc}', unicode: true), ' '),
        ),
      )
      .text;

  /// Guarda no histórico o que acabou de ser exportado. `false` só se a
  /// gravação falhou.
  Future<bool> _save(QrFormResult data) async {
    final content = HistoryContent.from(data.content);
    // Há conteúdo que não se guarda, por levar uma senha de Wi-Fi.
    if (content == null) return true;
    switch (await _history.save(content: content, style: data.style)) {
      case Err():
        return false;
      case Ok(:final value):
        // `null`: a pessoa desativou o histórico.
        if (value != null) _changes.announce();
        return true;
    }
  }
}
