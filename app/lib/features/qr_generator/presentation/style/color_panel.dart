import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/scaled_text.dart';
import '../../domain/qr_style.dart';
import '../preview/qr_preview.dart';
import 'channel_slider.dart';
import 'qr_style_view_model.dart';

/// A amostra, o HEX e os três canais da cor em edição.
class ColorPanel extends StatelessWidget {
  const ColorPanel({
    super.key,
    required this.color,
    required this.swatchLabel,
    required this.controllers,
    required this.focusNodes,
    required this.errorField,
    required this.errorText,
    required this.onTyped,
    required this.onSlid,
  });

  final QrColor color;
  final String swatchLabel;
  final Map<ColorField, TextEditingController> controllers;
  final Map<ColorField, FocusNode> focusNodes;

  /// O campo marcado como inválido e o motivo.
  final ColorField? errorField;
  final String? errorText;
  final void Function(ColorField field, String text) onTyped;
  final void Function(RgbChannel channel, int value) onSlid;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.screenMargin,
            14,
            AppSizes.screenMargin,
            6,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final swatch = Semantics(
                container: true,
                image: true,
                label: swatchLabel,
                child: Container(
                  width: AppSizes.colorSwatch,
                  height: AppSizes.colorSwatch,
                  decoration: BoxDecoration(
                    color: displayColor(color),
                    borderRadius: BorderRadius.circular(AppRadii.control),
                    border: Border.all(
                      color: colors.control,
                      width: AppSizes.controlBorder,
                    ),
                  ),
                ),
              );
              final hex = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 4,
                children: [
                  ExcludeSemantics(
                    child: Text(
                      l10n.qrStyleHex,
                      style: AppText.support.copyWith(color: colors.secondary),
                    ),
                  ),
                  _input(context, ColorField.hex, l10n.qrStyleHex),
                ],
              );
              // Os sete caracteres precisam aparecer: sem lugar ao lado, a
              // amostra sobe.
              final beside = constraints.maxWidth - AppSizes.colorSwatch - 14;
              if (_hexWidth(context) <= beside) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: 14,
                  children: [
                    swatch,
                    Expanded(child: hex),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [swatch, hex],
              );
            },
          ),
        ),
        for (final (channel, letter, name) in [
          (RgbChannel.red, l10n.qrStyleRedLetter, l10n.qrStyleRed),
          (RgbChannel.green, l10n.qrStyleGreenLetter, l10n.qrStyleGreen),
          (RgbChannel.blue, l10n.qrStyleBlueLetter, l10n.qrStyleBlue),
        ])
          Container(
            margin: const EdgeInsets.symmetric(
              horizontal: AppSizes.screenMargin,
            ),
            // Separa os campos quando a fonte grande os faz encher a linha.
            padding: EdgeInsets.symmetric(
              vertical: MediaQuery.textScalerOf(context).scale(2),
            ),
            constraints: const BoxConstraints(minHeight: AppSizes.channelRow),
            child: Row(
              // A área do cursor passa do trilho: o vão à vista continua 12.
              spacing: 12 - ChannelSlider.overhang,
              children: [
                ExcludeSemantics(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 16),
                    child: Text(letter, style: AppText.bodyStrong),
                  ),
                ),
                Expanded(
                  child: ChannelSlider(
                    label: name,
                    value: switch (channel) {
                      RgbChannel.red => color.red,
                      RgbChannel.green => color.green,
                      RgbChannel.blue => color.blue,
                    },
                    onChanged: (value) => onSlid(channel, value),
                    from: _with(channel, 0),
                    to: _with(channel, 255),
                  ),
                ),
                SizedBox(
                  // Cabem três algarismos, mesmo com a fonte grande.
                  width: max(
                    64,
                    3.6 *
                        MediaQuery.textScalerOf(context)
                            .scale(AppText.body.fontSize!),
                  ),
                  child: _input(context, ColorField.of(channel), name),
                ),
              ],
            ),
          ),
      ],
    );
  }

  /// A cor atual com [value] no [channel].
  Color _with(RgbChannel channel, int value) {
    final current = displayColor(color);
    return switch (channel) {
      RgbChannel.red => current.withValues(red: value / 255),
      RgbChannel.green => current.withValues(green: value / 255),
      RgbChannel.blue => current.withValues(blue: value / 255),
    };
  }

  /// A largura de uma cor com os algarismos mais largos, mais o cursor e a
  /// folga de dentro do campo.
  static double _hexWidth(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final painter = TextPainter(
      text: TextSpan(
        text: '#DDDDDD',
        style: scaledStyle(AppText.bodyStrong, scaler),
      ),
      textDirection: Directionality.of(context),
      textScaler: scaler,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width + 4 + 2 * _hexPadding;
  }

  static const _hexPadding = 14.0;

  Widget _input(BuildContext context, ColorField field, String label) {
    final colors = context.colors;
    final hex = field == ColorField.hex;
    final invalid = errorField == field;
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadii.control),
      borderSide: BorderSide(color: color, width: width),
    );
    final enabled = invalid
        ? border(colors.error, AppSizes.errorBorder)
        : border(colors.control, AppSizes.controlBorder);
    final focused = invalid
        ? enabled
        : border(colors.ink, AppSizes.currentBorder);
    final scaler = MediaQuery.textScalerOf(context);
    final style = scaledStyle(AppText.bodyStrong, scaler);
    return Semantics(
      label: label,
      hint: invalid ? errorText : null,
      child: TextField(
        controller: controllers[field],
        focusNode: focusNodes[field],
        keyboardType: hex ? TextInputType.text : TextInputType.number,
        textInputAction: TextInputAction.done,
        textCapitalization: hex
            ? TextCapitalization.characters
            : TextCapitalization.none,
        textAlign: hex ? TextAlign.start : TextAlign.center,
        autocorrect: false,
        enableSuggestions: false,
        smartDashesType: SmartDashesType.disabled,
        smartQuotesType: SmartQuotesType.disabled,
        inputFormatters: const [_PasteLimit()],
        style: style.copyWith(color: colors.ink),
        cursorColor: colors.ink,
        onChanged: (text) => onTyped(field, text),
        decoration: InputDecoration(
          isDense: true,
          contentPadding: EdgeInsets.symmetric(
            horizontal: hex ? _hexPadding : 8,
            vertical: 13,
          ),
          constraints: const BoxConstraints(minHeight: AppSizes.minTouch),
          enabledBorder: enabled,
          focusedBorder: focused,
        ),
      ),
    );
  }
}

/// Segura uma colagem enorme sem transformá-la em um valor válido: o que passa
/// do limite termina em reticências, que nenhum campo aceita. Cortar o texto
/// aplicaria outra cor sem avisar.
class _PasteLimit extends TextInputFormatter {
  const _PasteLimit();

  /// Em unidades UTF-16: um só caractere visível pode ter milhares delas.
  static const max = 64;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.length <= max) return newValue;
    // Fica só com caracteres visíveis inteiros: um emoji não é partido ao meio.
    final kept = StringBuffer();
    for (final character in newValue.text.characters) {
      if (kept.length + character.length > max) break;
      kept.write(character);
    }
    final text = '$kept…';
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
