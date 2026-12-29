import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/result.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/choice_group.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/tool_header.dart';
import '../../domain/logo_picker.dart';
import '../../domain/qr_content.dart';
import '../../domain/qr_encoder.dart';
import '../../domain/qr_matrix.dart';
import '../../domain/qr_style.dart';
import '../preview/appearance_actions.dart';
import '../preview/contrast_message.dart';
import '../preview/qr_preview.dart';
import 'color_panel.dart';
import 'logo_panel.dart';
import 'qr_style_view_model.dart';

/// Abaixo desta altura útil a ação principal rola junto com o conteúdo, como na
/// tela de criação.
const _minHeightForFixedAction = 320.0;

/// Aparência do código: cor do código, cor do fundo e logo.
///
/// Fecha devolvendo a nova [QrStyle] em "Usar esta aparência", ou `null` em
/// Voltar.
class QrStyleScreen extends StatelessWidget {
  const QrStyleScreen({
    super.key,
    required this.target,
    required this.style,
    required this.encoder,
    required this.picker,
    this.matrix,
  });

  /// A aba aberta primeiro.
  final QrStyleTarget target;
  final QrStyle style;
  final LogoPicker picker;

  /// O código do conteúdo atual. Sem ele, a prévia usa um código de exemplo,
  /// gerado por [encoder].
  final QrMatrix? matrix;
  final QrEncoder encoder;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => QrStyleViewModel(picker, style: style, target: target),
      child: _StyleForm(matrix: matrix, encoder: encoder),
    );
  }
}

class _StyleForm extends StatefulWidget {
  const _StyleForm({required this.matrix, required this.encoder});

  final QrMatrix? matrix;
  final QrEncoder encoder;

  @override
  State<_StyleForm> createState() => _StyleFormState();
}

class _StyleFormState extends State<_StyleForm> {
  late final QrStyleViewModel _viewModel;
  final _controllers = <ColorField, TextEditingController>{};
  final _focusNodes = <ColorField, FocusNode>{};
  final _errorKey = GlobalKey();
  QrMatrix? _sample;

  /// O último erro anunciado.
  String? _announced;

  /// O último tipo de contraste anunciado.
  late Type _contrast;

  @override
  void initState() {
    super.initState();
    _viewModel = context.read<QrStyleViewModel>();
    for (final field in ColorField.values) {
      _controllers[field] = TextEditingController(text: _viewModel.text(field));
      final node = FocusNode();
      node.addListener(() {
        if (!node.hasFocus) _viewModel.leave(field);
      });
      _focusNodes[field] = node;
    }
    _contrast = _viewModel.style.contrast.runtimeType;
    _viewModel.addListener(_onChange);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.matrix != null || _sample != null) return;
    final content = TextContent.create(AppLocalizations.of(context).appTitle);
    if (content case Ok(:final value)) {
      if (widget.encoder.encode(value) case Ok(value: final matrix)) {
        _sample = matrix;
      }
    }
  }

  @override
  void dispose() {
    _viewModel.removeListener(_onChange);
    for (final node in _focusNodes.values) {
      node.dispose();
    }
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _onChange() {
    // Um valor que veio do outro formato ou do cursor entra no campo. O que
    // está sendo digitado já é igual e não é tocado.
    for (final MapEntry(key: field, value: controller)
        in _controllers.entries) {
      final text = _viewModel.text(field);
      if (controller.text != text) {
        controller.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
      }
    }
    _announceError();
    _announceContrast();
  }

  void _announce(String message) => SemanticsService.sendAnnouncement(
    View.of(context),
    message,
    Directionality.of(context),
  );

  /// O número muda a cada passo do cursor: só a troca entre bom, baixo e código
  /// claro é anunciada.
  void _announceContrast() {
    if (!mounted) return;
    final contrast = _viewModel.style.contrast;
    if (contrast.runtimeType == _contrast) return;
    _contrast = contrast.runtimeType;
    _announce(contrastMessage(AppLocalizations.of(context), contrast));
  }

  /// O motivo do erro de cor ou de logo que está na tela.
  String? _error(AppLocalizations l10n) {
    if (_viewModel.target == QrStyleTarget.logo) {
      return switch (_viewModel.logo) {
        LogoDenied() => l10n.qrLogoDeniedTitle,
        LogoRejected() => l10n.qrLogoInvalidTitle,
        LogoIdle() || LogoPicking() => null,
      };
    }
    return _colorError(l10n);
  }

  String? _colorError(AppLocalizations l10n) =>
      switch (_viewModel.invalidField) {
        null => null,
        ColorField.hex => l10n.qrStyleHexError(_viewModel.color.hex),
        _ => l10n.qrStyleChannelError(_viewModel.color.hex),
      };

  void _announceError() {
    if (!mounted) return;
    final error = _error(AppLocalizations.of(context));
    if (error == _announced) return;
    _announced = error;
    if (error == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _announce(error);
      // Com o teclado aberto, o motivo pode estar fora da vista.
      final notice = _errorKey.currentContext;
      if (notice != null) {
        Scrollable.ensureVisible(
          notice,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        );
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _unfocus() => FocusManager.instance.primaryFocus?.unfocus();

  void _select(int index) {
    _unfocus();
    _viewModel.select(QrStyleTarget.values[index]);
  }

  void _use() {
    _unfocus();
    Navigator.of(context).pop(_viewModel.style);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final viewModel = context.watch<QrStyleViewModel>();
    final style = viewModel.style;
    final onLogo = viewModel.target == QrStyleTarget.logo;
    final colorError = onLogo ? null : _colorError(l10n);
    final logoFailed =
        onLogo &&
        (viewModel.logo is LogoDenied || viewModel.logo is LogoRejected);

    final action = _ActionArea(
      child: PrimaryButton(
        label: l10n.qrStyleUse,
        // Enquanto a imagem é preparada, sair perderia a escolha.
        onPressed: viewModel.logo is LogoPicking ? null : _use,
      ),
    );

    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        excludeFromSemantics: true,
        onTap: _unfocus,
        child: Column(
          children: [
            ToolHeader(title: l10n.qrStyleTitle),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final fixed =
                      constraints.maxHeight >= _minHeightForFixedAction;
                  return Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: 12,
                                  bottom: 10,
                                ),
                                child: Center(
                                  child: SizedBox(
                                    width: AppSizes.qrPreviewMax,
                                    child: QrPreview(
                                      matrix: widget.matrix ?? _sample,
                                      style: style,
                                      semanticLabel: l10n.qrStylePreview,
                                    ),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSizes.screenMargin,
                                ),
                                child: ChoiceGroup(
                                  labels: [
                                    l10n.qrColorCode,
                                    l10n.qrColorBackground,
                                    l10n.qrLogo,
                                  ],
                                  selected: viewModel.target.index,
                                  onSelected: _select,
                                ),
                              ),
                              if (onLogo)
                                LogoPanel(
                                  hasLogo: style.logo != null,
                                  state: viewModel.logo,
                                  onPick: viewModel.pickLogo,
                                  onRemove: viewModel.removeLogo,
                                )
                              else
                                ColorPanel(
                                  color: viewModel.color,
                                  swatchLabel:
                                      viewModel.target == QrStyleTarget.code
                                      ? l10n.qrStyleCodeSwatch(
                                          viewModel.color.hex,
                                        )
                                      : l10n.qrStyleBackgroundSwatch(
                                          viewModel.color.hex,
                                        ),
                                  controllers: _controllers,
                                  focusNodes: _focusNodes,
                                  errorField: viewModel.invalidField,
                                  errorText: colorError,
                                  onTyped: viewModel.type,
                                  onSlid: viewModel.slide,
                                ),
                              if (colorError != null)
                                KeyedSubtree(
                                  key: _errorKey,
                                  child: Notice.error(
                                    colorError,
                                    tight: true,
                                    live: false,
                                  ),
                                )
                              else if (!logoFailed)
                                _contrastNotice(l10n, style),
                              const SizedBox(height: 12),
                              if (!fixed) action,
                            ],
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
  }

  Widget _contrastNotice(AppLocalizations l10n, QrStyle style) {
    final contrast = style.contrast;
    final message = contrastMessage(l10n, contrast);
    return contrast is GoodContrast
        ? Notice.good(message, tight: true)
        : Notice.error(message, tight: true, live: false);
  }
}

class _ActionArea extends StatelessWidget {
  const _ActionArea({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSizes.screenMargin,
        12,
        AppSizes.screenMargin,
        safe + 8 > AppSizes.screenMargin ? safe + 8 : AppSizes.screenMargin,
      ),
      child: child,
    );
  }
}
