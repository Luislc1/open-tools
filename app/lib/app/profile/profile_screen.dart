import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/theme/tokens.dart';
import '../../shared/widgets/tab_title.dart';

/// O Perfil vazio. O preenchimento, o tema, o histórico e o Sobre são da T-11.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            0,
            AppSizes.topTabTitle,
            0,
            MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            TabTitle(l10n.tabProfile),
            Container(
              margin: const EdgeInsets.fromLTRB(
                AppSizes.screenMargin,
                18,
                AppSizes.screenMargin,
                0,
              ),
              padding: const EdgeInsets.all(AppSizes.screenMargin),
              color: colors.ink,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MediaQuery.withClampedTextScaling(
                    maxScaleFactor: AppTextScale.large,
                    child: Text(
                      l10n.profileCardTitle,
                      style: AppText.headline.copyWith(
                        color: colors.background,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.profileCardMessage,
                    style: AppText.support.copyWith(color: colors.background),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.screenMargin,
                10,
                AppSizes.screenMargin,
                0,
              ),
              child: Text(
                l10n.profilePrivacyNote,
                style: AppText.support.copyWith(color: colors.secondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
