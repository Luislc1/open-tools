import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/choice_group.dart';
import '../../../../shared/widgets/line_icon.dart';
import '../../domain/qr_style.dart';
import 'qr_preview.dart';

/// Qual parte da aparência a pessoa quer mudar.
enum QrStyleTarget { code, background, logo }

/// Código, Fundo e Logo, em linha, perto do polegar.
class AppearanceActions extends StatelessWidget {
  const AppearanceActions({
    super.key,
    required this.style,
    required this.onSelected,
  });

  final QrStyle style;
  final ValueChanged<QrStyleTarget> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final logo = style.logo;
    const plus = LineIcon(LineIcons.plus);
    return ChoiceGroup(
      labels: [l10n.qrColorCode, l10n.qrColorBackground, l10n.qrLogo],
      leadings: [
        _Swatch(style.codeColor),
        _Swatch(style.backgroundColor),
        logo == null
            ? plus
            : Image(
                image: logoProvider(context, logo, AppSizes.optionSwatch),
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => plus,
              ),
      ],
      // A amostra não diz a cor a quem não a vê.
      semanticValues: [style.codeColor.hex, style.backgroundColor.hex, null],
      selected: null,
      onSelected: (index) => onSelected(QrStyleTarget.values[index]),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch(this.color);

  final QrColor color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppSizes.optionSwatch,
      height: AppSizes.optionSwatch,
      decoration: BoxDecoration(
        color: displayColor(color),
        borderRadius: BorderRadius.circular(AppRadii.swatch),
        border: Border.all(
          color: context.colors.control,
          width: AppSizes.controlBorder,
        ),
      ),
    );
  }
}
