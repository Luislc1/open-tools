import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'notice.dart';

/// Campo de formulário com o rótulo ao lado, ou acima com fonte ampliada, e o
/// erro logo abaixo. O controller é de quem usa.
class LabeledField extends StatefulWidget {
  const LabeledField({
    super.key,
    required this.label,
    required this.controller,
    this.labelWidth = AppSizes.fieldLabelWidth,
    this.hint,
    this.errorText,
    this.trailing,
    this.focusNode,
    this.keyboardType,
    this.textInputAction,
    this.obscureText = false,
    this.autocorrect = true,
    this.secret = false,
    this.multiline = false,
    this.textCapitalization = TextCapitalization.none,
    this.ellipsize = false,
    this.inputFormatters,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;

  /// [AppSizes.shortFieldLabelWidth] quando o valor precisa de mais espaço.
  final double labelWidth;
  final String? hint;

  /// Diz o que houve e como corrigir. Os dados digitados continuam no campo.
  final String? errorText;

  /// Ação ao lado do valor, como "Mostrar".
  final Widget? trailing;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;

  /// Desligue para link, telefone e e-mail: o teclado não troca palavras, aspas
  /// nem travessões.
  final bool autocorrect;

  /// Conteúdo secreto, como uma senha, mesmo enquanto está à mostra: o teclado
  /// não corrige, não sugere e não troca aspas nem travessões.
  final bool secret;

  /// Texto de várias linhas, sempre com o rótulo em cima. O valor longo rola
  /// dentro do campo.
  final bool multiline;
  final TextCapitalization textCapitalization;

  /// Fora de edição, o valor que não cabe termina em reticências. Só para campo
  /// de uma linha e sem segredo.
  final bool ellipsize;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;

  @override
  State<LabeledField> createState() => _LabeledFieldState();
}

class _LabeledFieldState extends State<LabeledField> {
  FocusNode? _ownFocusNode;

  FocusNode get _focusNode =>
      widget.focusNode ?? (_ownFocusNode ??= FocusNode());

  @override
  void dispose() {
    _ownFocusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final LabeledField(
      :label,
      :controller,
      :labelWidth,
      :hint,
      :errorText,
      :trailing,
      :keyboardType,
      :textInputAction,
      :obscureText,
      :multiline,
      :textCapitalization,
      :ellipsize,
      :inputFormatters,
      :onChanged,
    ) = widget;
    final secret = widget.secret || obscureText;
    final plain = secret || !widget.autocorrect;
    final colors = context.colors;
    final error = errorText;
    final stacked =
        multiline || AppTextScale.of(context) >= AppTextScale.stackedLabel;

    // O rótulo visível sai da árvore de acessibilidade e vira o nome do campo.
    // Tocar nele foca o campo.
    final name = ExcludeSemantics(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _focusNode.requestFocus,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: stacked ? 0 : AppSizes.minTouch,
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            heightFactor: 1,
            child: Text(
              label,
              style: AppText.body.copyWith(color: colors.secondary),
            ),
          ),
        ),
      ),
    );
    Widget buildInput(Color color, [ScrollController? scroll]) => Semantics(
      label: label,
      child: TextField(
        controller: controller,
        focusNode: _focusNode,
        scrollController: scroll,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        obscureText: obscureText,
        minLines: multiline ? 3 : null,
        maxLines: multiline ? 3 : 1,
        textCapitalization: textCapitalization,
        autocorrect: !plain,
        enableSuggestions: !plain,
        smartDashesType: plain
            ? SmartDashesType.disabled
            : SmartDashesType.enabled,
        smartQuotesType: plain
            ? SmartQuotesType.disabled
            : SmartQuotesType.enabled,
        enableIMEPersonalizedLearning: !secret,
        onChanged: onChanged,
        inputFormatters: inputFormatters,
        style: AppText.bodyStrong.copyWith(color: color),
        cursorColor: colors.ink,
        decoration: InputDecoration(
          isCollapsed: true,
          border: InputBorder.none,
          hintText: hint,
          hintStyle: AppText.bodyStrong.copyWith(color: colors.secondary),
          // A área de toque tem a altura mínima, não só a linha do texto.
          contentPadding: multiline
              ? const EdgeInsets.only(top: 6)
              : const EdgeInsets.symmetric(vertical: 11),
        ),
      ),
    );
    final value = Row(
      children: [
        Expanded(
          child: ellipsize
              ? _Ellipsized(
                  controller: controller,
                  focusNode: _focusNode,
                  color: colors.ink,
                  builder: buildInput,
                )
              : buildInput(colors.ink),
        ),
        if (trailing != null) ...[const SizedBox(width: 8), trailing],
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          margin: const EdgeInsets.symmetric(horizontal: AppSizes.screenMargin),
          constraints: const BoxConstraints(minHeight: AppSizes.fieldHeight),
          alignment: Alignment.center,
          padding: multiline
              ? const EdgeInsets.fromLTRB(0, 16, 0, 12)
              : stacked
              ? const EdgeInsets.fromLTRB(0, 10, 0, 4)
              : null,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: error == null ? colors.control : colors.error,
                width: error == null
                    ? AppSizes.controlBorder
                    : AppSizes.errorBorder,
              ),
            ),
          ),
          child: stacked
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [name, value],
                )
              : Row(
                  children: [
                    SizedBox(width: labelWidth, child: name),
                    Expanded(child: value),
                  ],
                ),
        ),
        if (error != null) Notice.error(error),
      ],
    );
  }
}

/// O `TextField` não faz reticências. Fora de edição, o texto dele fica
/// transparente e um [Text] igual aparece no lugar. O VoiceOver continua lendo
/// o campo, com o valor inteiro.
class _Ellipsized extends StatefulWidget {
  const _Ellipsized({
    required this.controller,
    required this.focusNode,
    required this.color,
    required this.builder,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final Color color;
  final Widget Function(Color color, ScrollController scroll) builder;

  @override
  State<_Ellipsized> createState() => _EllipsizedState();
}

class _EllipsizedState extends State<_Ellipsized> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_rewind);
  }

  @override
  void didUpdateWidget(_Ellipsized oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode == widget.focusNode) return;
    oldWidget.focusNode.removeListener(_rewind);
    widget.focusNode.addListener(_rewind);
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_rewind);
    _scroll.dispose();
    super.dispose();
  }

  /// Fora de edição aparece o começo do valor. O campo transparente volta para
  /// lá também, para o próximo toque cair onde a pessoa vê.
  void _rewind() {
    if (!widget.focusNode.hasFocus && _scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.controller, widget.focusNode]),
      builder: (context, _) {
        final editing = widget.focusNode.hasFocus;
        return Stack(
          children: [
            widget.builder(
              editing ? widget.color : Colors.transparent,
              _scroll,
            ),
            if (!editing)
              Positioned.fill(
                child: IgnorePointer(
                  child: ExcludeSemantics(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        widget.controller.text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.bodyStrong.copyWith(color: widget.color),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
