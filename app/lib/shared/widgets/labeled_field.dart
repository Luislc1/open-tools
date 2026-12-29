import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'notice.dart';

/// Campo de formulário com o rótulo ao lado, ou acima com fonte ampliada, e o
/// erro logo abaixo. O controller é de quem usa.
class LabeledField extends StatelessWidget {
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
  final bool autocorrect;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final error = errorText;
    final stacked = AppTextScale.of(context) >= AppTextScale.stackedLabel;

    // O rótulo visível sai da árvore de acessibilidade e vira o nome do campo.
    final name = ExcludeSemantics(
      child: Text(label, style: AppText.body.copyWith(color: colors.secondary)),
    );
    final input = Semantics(
      label: label,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        obscureText: obscureText,
        autocorrect: autocorrect,
        enableSuggestions: autocorrect,
        onChanged: onChanged,
        style: AppText.bodyStrong.copyWith(color: colors.ink),
        cursorColor: colors.ink,
        decoration: InputDecoration(
          isCollapsed: true,
          border: InputBorder.none,
          hintText: hint,
          hintStyle: AppText.bodyStrong.copyWith(color: colors.secondary),
          // A área de toque tem a altura mínima, não só a linha do texto.
          contentPadding: const EdgeInsets.symmetric(vertical: 11),
        ),
      ),
    );
    final value = Row(
      children: [
        Expanded(child: input),
        if (trailing != null) ...[const SizedBox(width: 8), trailing!],
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          margin: const EdgeInsets.symmetric(horizontal: AppSizes.screenMargin),
          constraints: const BoxConstraints(minHeight: AppSizes.fieldHeight),
          alignment: Alignment.center,
          padding: stacked ? const EdgeInsets.fromLTRB(0, 10, 0, 4) : null,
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
