import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/line_icon.dart';
import '../../domain/qr_content.dart';

/// A escolha da segurança da rede, com o mesmo formato dos campos.
class SecurityField extends StatelessWidget {
  const SecurityField({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final WifiSecurity value;
  final ValueChanged<WifiSecurity> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final stacked = AppTextScale.of(context) >= AppTextScale.stackedLabel;
    String name(WifiSecurity security) => switch (security) {
      WifiSecurity.wpa => l10n.qrSecurityWpa,
      WifiSecurity.wep => l10n.qrSecurityWep,
      WifiSecurity.open => l10n.qrSecurityOpen,
    };

    final label = Text(
      l10n.qrFieldSecurity,
      style: AppText.body.copyWith(color: colors.secondary),
    );
    final chosen = Row(
      children: [
        Expanded(
          child: Text(
            name(value),
            style: AppText.bodyStrong.copyWith(color: colors.ink),
          ),
        ),
        const LineIcon(LineIcons.down),
      ],
    );

    // A margem fica fora da âncora, para a lista abrir alinhada ao campo.
    final anchor = MenuAnchor(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(colors.background),
        elevation: const WidgetStatePropertyAll(0),
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            side: BorderSide(
              color: colors.control,
              width: AppSizes.controlBorder,
            ),
          ),
        ),
      ),
      menuChildren: [
        for (final security in WifiSecurity.values)
          // Papel, seleção e texto em um só nó para o VoiceOver.
          MergeSemantics(
            child: Semantics(
              button: true,
              selected: security == value,
              child: MenuItemButton(
                onPressed: () => onChanged(security),
                style: MenuItemButton.styleFrom(
                  minimumSize: const Size(200, AppSizes.buttonHeight),
                  shape: const RoundedRectangleBorder(),
                  foregroundColor: colors.ink,
                  textStyle: security == value
                      ? AppText.bodyStrong
                      : AppText.body,
                ),
                child: Text(name(security)),
              ),
            ),
          ),
      ],
      builder: (context, menu, _) => MergeSemantics(
        child: Semantics(
          button: true,
          child: InkWell(
            onTap: () => menu.isOpen ? menu.close() : menu.open(),
            child: Container(
              constraints: const BoxConstraints(
                minHeight: AppSizes.fieldHeight,
              ),
              alignment: Alignment.center,
              padding: stacked ? const EdgeInsets.fromLTRB(0, 10, 0, 14) : null,
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: colors.control,
                    width: AppSizes.controlBorder,
                  ),
                ),
              ),
              child: stacked
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [label, const SizedBox(height: 10), chosen],
                    )
                  : Row(
                      children: [
                        SizedBox(width: AppSizes.fieldLabelWidth, child: label),
                        Expanded(child: chosen),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.screenMargin),
      child: anchor,
    );
  }
}
