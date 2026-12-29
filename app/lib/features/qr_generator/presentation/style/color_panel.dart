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
          child: Row(
            spacing: 16,
            children: [
              Semantics(
                container: true,
                image: true,
                label: swatchLabel,
                child: Container(
                  width: AppSizes.colorSwatchLarge,
                  height: AppSizes.colorSwatchLarge,
                  decoration: BoxDecoration(
                    color: displayColor(color),
                    border: Border.all(
                      color: colors.control,
                      width: AppSizes.controlBorder,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ExcludeSemantics(
                      child: Text(
                        l10n.qrStyleHex,
                        style: AppText.caption.copyWith(
                          color: colors.secondary,
                        ),
                      ),
                    ),
                    _input(context, ColorField.hex, l10n.qrStyleHex),
                  ],
                ),
              ),
            ],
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
            constraints: const BoxConstraints(minHeight: AppSizes.channelRow),
            child: Row(
              spacing: 14,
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
                  ),
                ),
                SizedBox(
                  // Cabem três algarismos, mesmo com a fonte grande.
                  width: max(
                    52,
                    2.4 *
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

  Widget _input(BuildContext context, ColorField field, String label) {
    final colors = context.colors;
    final hex = field == ColorField.hex;
    final invalid = errorField == field;
    final line = UnderlineInputBorder(
      borderRadius: BorderRadius.zero,
      borderSide: BorderSide(
        color: invalid ? colors.error : colors.control,
        width: invalid ? AppSizes.errorBorder : AppSizes.controlBorder,
      ),
    );
    // O HEX é grande e para de ampliar antes, como os outros títulos.
    final scaler = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: hex ? AppTextScale.large : AppTextScale.max);
    final style = scaledStyle(hex ? AppText.hex : AppText.bodyStrong, scaler);
    return Semantics(
      label: label,
      hint: invalid ? errorText : null,
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: scaler),
        child: TextField(
          controller: controllers[field],
          focusNode: focusNodes[field],
          keyboardType: hex ? TextInputType.text : TextInputType.number,
          textInputAction: TextInputAction.done,
          textCapitalization: hex
              ? TextCapitalization.characters
              : TextCapitalization.none,
          textAlign: hex ? TextAlign.start : TextAlign.end,
          autocorrect: false,
          enableSuggestions: false,
          smartDashesType: SmartDashesType.disabled,
          smartQuotesType: SmartQuotesType.disabled,
          inputFormatters: [LengthLimitingTextInputFormatter(hex ? 7 : 3)],
          style: style.copyWith(color: colors.ink),
          cursorColor: colors.ink,
          onChanged: (text) => onTyped(field, text),
          decoration: InputDecoration(
            isDense: true,
            contentPadding: EdgeInsets.symmetric(vertical: hex ? 2 : 11),
            constraints: const BoxConstraints(minHeight: AppSizes.minTouch),
            enabledBorder: line,
            focusedBorder: line,
          ),
        ),
      ),
    );
  }
}
