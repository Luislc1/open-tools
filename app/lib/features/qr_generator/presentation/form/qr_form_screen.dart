import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/action_area.dart';
import '../../../../shared/widgets/choice_group.dart';
import '../../../../shared/widgets/flex_slot_column.dart';
import '../../../../shared/widgets/labeled_field.dart';
import '../../../../shared/widgets/line_icon.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/tool_header.dart';
import '../../domain/host_name.dart';
import '../../domain/qr_appearance_check.dart';
import '../../domain/qr_content.dart';
import '../../domain/qr_encoder.dart';
import '../../domain/qr_style.dart';
import '../preview/appearance_actions.dart';
import '../preview/qr_preview.dart';
import '../preview/reading_check.dart';
import '../preview/reading_notices.dart';
import '../privacy_cover.dart';
import 'form_messages.dart';
import 'length_limit.dart';
import 'qr_form_values.dart';
import 'qr_form_view_model.dart';
import 'security_field.dart';

/// Abaixo desta altura útil, como com o teclado aberto em um aparelho pequeno,
/// a ação principal rola junto com o conteúdo.
const _minHeightForFixedAction = 320.0;

/// Criação de um QR Code: prévia, tipo, campos e a ação para seguir.
class QrFormScreen extends StatelessWidget {
  const QrFormScreen({
    super.key,
    required this.encoder,
    required this.check,
    required this.onExport,
    required this.onCustomize,
    this.initialValues = const QrFormValues(),
    this.initialStyle = const QrStyle(),
    this.logoMissing = false,
  });

  final QrEncoder encoder;

  /// A conferência de leitura mostrada abaixo dos campos.
  final QrAppearanceCheck check;

  /// Toque em "Exportar". Enquanto o retorno não termina, outro toque é
  /// ignorado.
  final Future<void> Function(QrFormResult result) onExport;

  /// Toque em Código, Fundo ou Logo. `result` é `null` sem conteúdo válido. A
  /// aparência devolvida passa a valer; `null` mantém a atual.
  final Future<QrStyle?> Function(
    QrStyleTarget target,
    QrStyle style,
    QrFormResult? result,
  )
  onCustomize;

  /// Lidos só quando a tela é criada.
  final QrFormValues initialValues;
  final QrStyle initialStyle;

  /// O logo de um item reaberto não pôde ser lido.
  final bool logoMissing;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => QrFormViewModel(
        encoder,
        check,
        initialValues: initialValues,
        initialStyle: initialStyle,
      ),
      child: _QrForm(
        onExport: onExport,
        onCustomize: onCustomize,
        logoMissing: logoMissing,
      ),
    );
  }
}

class _QrForm extends StatefulWidget {
  const _QrForm({
    required this.onExport,
    required this.onCustomize,
    required this.logoMissing,
  });

  final bool logoMissing;

  final Future<void> Function(QrFormResult) onExport;
  final Future<QrStyle?> Function(QrStyleTarget, QrStyle, QrFormResult?)
  onCustomize;

  @override
  State<_QrForm> createState() => _QrFormState();
}

class _QrFormState extends State<_QrForm> {
  late final QrFormViewModel _viewModel;
  final _controllers = <QrInput, TextEditingController>{};
  final _focusNodes = <QrInput, FocusNode>{};
  final _fieldKeys = {for (final input in QrInput.values) input: GlobalKey()};
  bool _passwordShown = false;
  late final AppLifecycleListener _lifecycle;

  /// O último erro mostrado, para anunciar e rolar só quando ele muda, e o
  /// tipo em que a tela estava.
  (QrInput, String)? _lastError;
  QrFormType? _lastType;

  /// A última frase da conferência de leitura anunciada.
  String? _spokenReading;

  /// A altura que o teclado ocupava.
  double _keyboard = 0;

  @override
  void initState() {
    super.initState();
    _viewModel = context.read<QrFormViewModel>();
    // Ao sair da frente, a senha não fica à mostra na miniatura do app.
    _lifecycle = AppLifecycleListener(onInactive: _hidePassword);
    for (final input in QrInput.values) {
      _controllers[input] = _PrivateController(_viewModel.value(input));
      final node = FocusNode();
      node.addListener(() {
        if (node.hasFocus) return;
        _viewModel.leave(input);
        _revealError(input);
      });
      _focusNodes[input] = node;
    }
    _viewModel.addListener(_reportError);
    _viewModel.addListener(_reportReading);
    WidgetsBinding.instance.addPostFrameCallback((_) => _reportError());
  }

  /// Ao abrir ou crescer o teclado, o campo em foco e o erro dele seguem à
  /// vista.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final grew = keyboard > _keyboard;
    _keyboard = keyboard;
    if (!grew) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (final MapEntry(key: input, value: node) in _focusNodes.entries) {
        if (node.hasFocus) _reveal(input);
      }
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _viewModel.removeListener(_reportError);
    _viewModel.removeListener(_reportReading);
    for (final node in _focusNodes.values) {
      node.dispose();
    }
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  /// O erro a mostrar e o campo em que ele fica.
  (QrInput, String)? _error(AppLocalizations l10n) {
    if (_viewModel.preview is QrPreviewOverCapacity) {
      return switch (_viewModel.type) {
        QrFormType.wifi => (
          _viewModel.security == WifiSecurity.open
              ? QrInput.ssid
              : QrInput.password,
          l10n.qrTooLongWifi,
        ),
        QrFormType.link => (QrInput.link, l10n.qrTooLongLink),
        QrFormType.text => (QrInput.text, l10n.qrTooLongText),
        QrFormType.contact => (QrInput.email, l10n.qrTooLongContact),
      };
    }
    final failure = _viewModel.visibleFailure;
    if (failure == null) return null;
    final input = switch (failure.field) {
      QrField.linkAddress => QrInput.link,
      QrField.text => QrInput.text,
      QrField.wifiName => QrInput.ssid,
      QrField.wifiPassword => QrInput.password,
      QrField.contactName => QrInput.contactName,
      QrField.contactPhone => QrInput.phone,
      QrField.contactEmail || QrField.contactPhoneOrEmail => QrInput.email,
    };
    return (input, failureMessage(l10n, failure));
  }

  void _reportError() {
    if (!mounted) return;
    final error = _error(AppLocalizations.of(context));
    final switched = _lastType != null && _lastType != _viewModel.type;
    final changed = error != _lastError;
    _lastType = _viewModel.type;
    _lastError = error;
    // Voltar a uma aba que já tinha erro não move a tela.
    if (error == null || !changed || switched) return;
    final (input, message) = error;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _announce(message);
      _reveal(input);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  /// A conferência se repete a cada pausa na digitação: só um resultado
  /// diferente do último é anunciado.
  void _reportReading() {
    if (!mounted) return;
    final result = _viewModel.result;
    if (result == null || _viewModel.reading == QrReading.none) return;
    final message = readingMessage(
      AppLocalizations.of(context),
      result.style,
      _viewModel.reading,
    );
    if (message == _spokenReading) return;
    _spokenReading = message;
    if (message != null) _announce(message);
  }

  /// Ao concluir o campo, o erro que já estava lá volta à vista: enquanto se
  /// digita, a rolagem segue o cursor.
  void _revealError(QrInput input) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _lastError?.$1 != input) return;
      // Passou para outro campo: quem rola é ele.
      if (_focusNodes.values.any((node) => node.hasFocus)) return;
      _reveal(input);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _announce(String message) => SemanticsService.sendAnnouncement(
    View.of(context),
    message,
    Directionality.of(context),
  );

  /// Rola o mínimo para o campo e o erro ficarem à vista. Se os dois não
  /// couberem, o erro tem a preferência: é o fim do campo que aparece.
  void _reveal(QrInput input) {
    final field = _fieldKeys[input]!.currentContext;
    if (field == null) return;
    // Não disputa com a rolagem que a pessoa está fazendo.
    final position = Scrollable.maybeOf(field)?.position;
    if (position == null ||
        position.userScrollDirection != ScrollDirection.idle) {
      return;
    }
    final policies = [
      ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      ScrollPositionAlignmentPolicy.keepVisibleAtStart,
    ];
    final hasError = _lastError?.$1 == input;
    for (final policy in hasError ? policies.reversed : policies) {
      Scrollable.ensureVisible(field, alignmentPolicy: policy);
    }
  }

  void _unfocus() => FocusManager.instance.primaryFocus?.unfocus();

  void _hidePassword() {
    if (_passwordShown) setState(() => _passwordShown = false);
  }

  void _selectType(int index) {
    _unfocus();
    _hidePassword();
    _viewModel.selectType(QrFormType.values[index]);
  }

  void _selectSecurity(WifiSecurity security) {
    _unfocus();
    _hidePassword();
    _viewModel.selectSecurity(security);
  }

  void _export() {
    _unfocus();
    _hidePassword();
    _viewModel.export(widget.onExport);
  }

  void _customize(QrStyleTarget target) {
    _unfocus();
    _hidePassword();
    _viewModel.customize(
      (style, result) => widget.onCustomize(target, style, result),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final viewModel = context.watch<QrFormViewModel>();
    final error = _error(l10n);

    final action = ActionArea(
      child: PrimaryButton(
        label: l10n.qrExport,
        onPressed: viewModel.result == null ? null : _export,
      ),
    );

    final screen = Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        excludeFromSemantics: true,
        onTap: _unfocus,
        child: Column(
          children: [
            ToolHeader(
              title: l10n.createTitle(_typeNames(l10n)[viewModel.type.index]),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // Com o teclado e a fonte grande, o botão fixo não deixa o
                  // campo e o erro aparecerem.
                  final crowded =
                      _keyboard > 0 &&
                      AppTextScale.of(context) >= AppTextScale.singleColumn;
                  final fixed =
                      !crowded &&
                      constraints.maxHeight >= _minHeightForFixedAction;
                  return Column(
                    children: [
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, viewport) => SingleChildScrollView(
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            child: _content(
                              viewModel,
                              error,
                              viewport.maxHeight,
                              action: fixed ? null : action,
                            ),
                          ),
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
    );
    // A rede leva a senha no código, mesmo com ela oculta no campo.
    return PrivacyCover(
      active:
          viewModel.type == QrFormType.wifi &&
          (viewModel.result != null ||
              viewModel.value(QrInput.password).isNotEmpty),
      child: screen,
    );
  }

  List<String> _typeNames(AppLocalizations l10n) => [
    l10n.qrTypeWifi,
    l10n.qrTypeLink,
    l10n.qrTypeText,
    l10n.qrTypeContact,
  ];

  /// Tipos, prévia, avisos da leitura, campos e aparência. A prévia ocupa o
  /// que sobra da altura visível.
  Widget _content(
    QrFormViewModel viewModel,
    (QrInput, String)? error,
    double viewport, {
    Widget? action,
  }) {
    final l10n = AppLocalizations.of(context);
    final large = AppTextScale.of(context) >= AppTextScale.singleColumn;
    final result = viewModel.result;
    final empty = result == null;
    const side = EdgeInsets.symmetric(horizontal: AppSizes.screenMargin);
    return FlexSlotColumn(
      viewport: viewport,
      slot: 1,
      slotMin:
          (large
              ? AppSizes.qrPreviewMinLarge
              : empty
              ? AppSizes.qrPreviewMinEmpty
              : AppSizes.qrPreviewMin) +
          _previewTop +
          _previewBottom(empty),
      slotMax: AppSizes.qrPreviewMax + _previewTop + _previewBottom(empty),
      children: [
        Padding(
          padding: side.copyWith(top: 12),
          child: ChoiceGroup(
            labels: _typeNames(l10n),
            icons: const [
              LineIcons.wifi,
              LineIcons.link,
              LineIcons.text,
              LineIcons.contact,
            ],
            selected: viewModel.type.index,
            onSelected: _selectType,
          ),
        ),
        Padding(
          padding: side.copyWith(
            top: _previewTop,
            bottom: _previewBottom(empty),
          ),
          child: Center(
            child: QrPreview(
              matrix: result?.matrix,
              style: viewModel.style,
              semanticLabel: _previewLabel(l10n, result?.content),
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Some quando a pessoa escolhe outro logo.
            if (widget.logoMissing && viewModel.style.logo == null)
              Notice.error(l10n.qrLogoNotLoaded, tight: true),
            if (result != null)
              ...readingNotices(l10n, result.style, viewModel.reading),
            if (empty && error == null)
              Notice.neutral(_guide(l10n, viewModel), centered: true),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: _fields(l10n, viewModel, error),
        ),
        Padding(
          padding: side.copyWith(bottom: 8),
          child: AppearanceActions(
            style: viewModel.style,
            onSelected: _customize,
          ),
        ),
        ?action,
      ],
    );
  }

  static const _previewTop = 12.0;

  static double _previewBottom(bool empty) => empty ? 12 : 8;

  List<Widget> _fields(
    AppLocalizations l10n,
    QrFormViewModel viewModel,
    (QrInput, String)? error,
  ) {
    Widget field(
      QrInput input,
      String label, {
      String? hint,
      TextInputType? keyboard,
      TextInputAction action = TextInputAction.next,
      TextCapitalization capitalization = TextCapitalization.none,
      bool autocorrect = false,
      bool multiline = false,
      bool secret = false,
      bool obscured = false,
      bool ellipsize = false,
      Widget? trailing,
      List<Widget> notes = const [],
    }) => KeyedSubtree(
      key: _fieldKeys[input],
      child: LabeledField(
        label: label,
        hint: hint,
        controller: _controllers[input]!,
        focusNode: _focusNodes[input],
        errorText: error?.$1 == input ? error!.$2 : null,
        keyboardType: keyboard,
        textInputAction: action,
        textCapitalization: capitalization,
        autocorrect: autocorrect,
        multiline: multiline,
        secret: secret,
        obscureText: obscured,
        trailing: trailing,
        ellipsize: ellipsize,
        notes: notes,
        inputFormatters: const [LengthLimit()],
        onChanged: (value) {
          // Sem senha escrita não há "Mostrar", e a próxima começa oculta.
          if (input == QrInput.password && value.isEmpty) _hidePassword();
          _viewModel.edit(input, value);
        },
      ),
    );

    return switch (viewModel.type) {
      QrFormType.wifi => [
        field(QrInput.ssid, l10n.qrFieldNetwork),
        if (viewModel.security != WifiSecurity.open)
          field(
            QrInput.password,
            l10n.qrFieldPassword,
            keyboard: TextInputType.visiblePassword,
            action: TextInputAction.done,
            secret: true,
            obscured: !_passwordShown,
            trailing: viewModel.value(QrInput.password).isEmpty
                ? null
                : TextButton(
                    onPressed: () =>
                        setState(() => _passwordShown = !_passwordShown),
                    child: Text(
                      _passwordShown
                          ? l10n.qrHidePassword
                          : l10n.qrShowPassword,
                      semanticsLabel: _passwordShown
                          ? l10n.qrHidePasswordLabel
                          : l10n.qrShowPasswordLabel,
                    ),
                  ),
          ),
        SecurityField(value: viewModel.security, onChanged: _selectSecurity),
      ],
      QrFormType.link => [
        field(
          QrInput.link,
          l10n.qrFieldAddress,
          keyboard: TextInputType.url,
          action: TextInputAction.done,
          ellipsize: true,
          notes: switch (viewModel.result?.content) {
            final LinkContent link => _linkNotices(l10n, link),
            _ => const [],
          },
        ),
      ],
      QrFormType.text => [
        field(
          QrInput.text,
          l10n.qrFieldMessage,
          keyboard: TextInputType.multiline,
          action: TextInputAction.newline,
          capitalization: TextCapitalization.sentences,
          autocorrect: true,
          multiline: true,
        ),
      ],
      QrFormType.contact => [
        field(
          QrInput.contactName,
          l10n.qrFieldName,
          keyboard: TextInputType.name,
          capitalization: TextCapitalization.words,
          autocorrect: true,
        ),
        field(QrInput.phone, l10n.qrFieldPhone, keyboard: TextInputType.phone),
        field(
          QrInput.email,
          l10n.qrFieldEmail,
          hint: l10n.qrFieldOptional,
          keyboard: TextInputType.emailAddress,
          action: TextInputAction.done,
        ),
      ],
    };
  }

  /// Para onde o link leva e o que conferir nele. Nada disso impede exportar.
  List<Widget> _linkNotices(AppLocalizations l10n, LinkContent link) => [
    // Isolado, para um domínio escrito da direita para a esquerda não
    // reordenar a frase.
    Notice.neutral(
      l10n.qrLinkOpens('\u2068${link.host}\u2069'),
      tight: true,
      info: true,
    ),
    if (hasNonLatinLetter(link.host))
      Notice.neutral(l10n.qrLinkOtherAlphabet, tight: true, info: true),
    if (link.address.toLowerCase().startsWith('http://'))
      Notice.neutral(l10n.qrLinkUnencrypted, tight: true, info: true),
  ];

  String _guide(AppLocalizations l10n, QrFormViewModel viewModel) =>
      switch (viewModel.type) {
        QrFormType.wifi when viewModel.security == WifiSecurity.open =>
          l10n.qrGuideWifiOpen,
        QrFormType.wifi when viewModel.passwordNotStored =>
          l10n.qrGuideWifiReopened,
        QrFormType.wifi => l10n.qrGuideWifi,
        QrFormType.link => l10n.qrGuideLink,
        QrFormType.text => l10n.qrGuideText,
        QrFormType.contact => l10n.qrGuideContact,
      };

  /// Nunca lê a senha nem o conteúdo, só o nome da rede.
  String _previewLabel(AppLocalizations l10n, QrContent? content) =>
      switch (content) {
        null => l10n.qrPreviewNone,
        WifiContent(:final ssid) => l10n.qrPreviewWifi(ssid),
        LinkContent() => l10n.qrPreviewLink,
        TextContent() => l10n.qrPreviewText,
        ContactContent() => l10n.qrPreviewContact,
      };
}

/// O `toString` padrão inclui o texto do campo, que não pode aparecer em
/// diagnóstico.
class _PrivateController extends TextEditingController {
  _PrivateController(String text) : super(text: text);

  @override
  String toString() => 'TextEditingController';
}
