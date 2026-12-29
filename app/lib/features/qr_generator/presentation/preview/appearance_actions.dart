import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/line_icon.dart';
import '../../domain/qr_style.dart';
import 'qr_preview.dart';

/// Qual parte da aparência a pessoa quer mudar.
enum QrStyleTarget { code, background, logo }

/// Código, Fundo e Logo: em coluna ao lado da prévia ou em linha abaixo dela.
class AppearanceActions extends StatelessWidget {
  const AppearanceActions({
    super.key,
    required this.style,
    required this.onSelected,
    required this.inRow,
  });

  final QrStyle style;
  final ValueChanged<QrStyleTarget> onSelected;
  final bool inRow;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final logo = style.logo;
    final items = [
      _Action(
        label: '${l10n.qrColorCode}\n${style.codeColor.hex}',
        color: displayColor(style.codeColor),
        onTap: () => onSelected(QrStyleTarget.code),
      ),
      _Action(
        label: '${l10n.qrColorBackground}\n${style.backgroundColor.hex}',
        color: displayColor(style.backgroundColor),
        onTap: () => onSelected(QrStyleTarget.background),
      ),
      _Action(
        label: l10n.qrLogo,
        onTap: () => onSelected(QrStyleTarget.logo),
        child: logo == null
            ? const LineIcon(LineIcons.plus)
            : Image(
                image: logoProvider(context, logo, AppSizes.colorSwatch),
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => const LineIcon(LineIcons.plus),
              ),
      ),
    ];
    return inRow
        ? Wrap(spacing: 12, runSpacing: 12, children: items)
        : Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: items,
          );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.label,
    required this.onTap,
    this.color,
    this.child,
  });

  final String label;
  final VoidCallback onTap;
  final Color? color;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: AppSizes.colorSwatch,
                height: AppSizes.colorSwatch,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(AppRadii.control),
                  border: Border.all(
                    color: colors.control,
                    width: AppSizes.controlBorder,
                  ),
                ),
                child: child,
              ),
              const SizedBox(height: 5),
              Text(label, style: AppText.support.copyWith(height: 1.2)),
            ],
          ),
        ),
      ),
    );
  }
}
