import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/theme/tokens.dart';
import '../../shared/widgets/scaled_text.dart';
import '../../shared/widgets/tool_header.dart';

/// A política de privacidade, como em `docs/design/telas/privacidade.html`.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sections = [
      (l10n.privacyCollectTitle, l10n.privacyCollectText),
      (l10n.privacyStoredTitle, l10n.privacyStoredText),
      (l10n.privacyDeleteTitle, l10n.privacyDeleteText),
      (l10n.privacyShareTitle, l10n.privacyShareText),
      (l10n.privacySourceTitle, l10n.privacySourceText),
    ];
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ToolHeader.neutral(title: l10n.aboutPrivacy),
          Expanded(
            child: ListView.separated(
              padding: EdgeInsets.fromLTRB(
                AppSizes.screenMargin,
                8,
                AppSizes.screenMargin,
                MediaQuery.paddingOf(context).bottom + 8,
              ),
              itemCount: sections.length,
              separatorBuilder: (context, index) =>
                  const Divider(height: 18 * 2 + AppSizes.divider),
              itemBuilder: (context, index) {
                final (title, text) = sections[index];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 6,
                  children: [
                    Semantics(
                      header: true,
                      // O primeiro título é o resumo da política.
                      child: index == 0
                          ? ScaledText(
                              title,
                              style: AppText.headline,
                              maxScale: AppTextScale.large,
                            )
                          : Text(title, style: AppText.button),
                    ),
                    Text(text),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
