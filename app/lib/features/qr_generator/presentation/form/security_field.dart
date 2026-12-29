import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/choice_group.dart';
import '../../domain/qr_content.dart';

/// A escolha da segurança da rede, com as três opções à vista.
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.screenMargin,
        0,
        AppSizes.screenMargin,
        AppSizes.fieldGap,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          Text(
            l10n.qrFieldSecurity,
            style: AppText.support.copyWith(color: context.colors.secondary),
          ),
          ChoiceGroup(
            labels: [
              for (final security in WifiSecurity.values)
                switch (security) {
                  WifiSecurity.wpa => l10n.qrSecurityWpa,
                  WifiSecurity.wep => l10n.qrSecurityWep,
                  WifiSecurity.open => l10n.qrSecurityOpen,
                },
            ],
            selected: value.index,
            onSelected: (index) => onChanged(WifiSecurity.values[index]),
          ),
        ],
      ),
    );
  }
}
