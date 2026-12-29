import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'scaled_text.dart';

/// Título de um grupo de conteúdo, como "Hoje" e "Tema", ou, em
/// [SectionTitle.large], de uma parte da tela, como "Em breve".
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.top = 22, this.bottom = 6})
    : _large = false;

  const SectionTitle.large(
    this.title, {
    super.key,
    this.top = 28,
    this.bottom = 6,
  }) : _large = true;

  final String title;

  /// Espaço acima e abaixo.
  final double top;
  final double bottom;
  final bool _large;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSizes.screenMargin,
        top,
        AppSizes.screenMargin,
        bottom,
      ),
      child: Semantics(
        header: true,
        child: _large
            ? ScaledText(
                title,
                style: AppText.headline,
                maxScale: AppTextScale.large,
              )
            : Text(
                title,
                style: AppText.support.copyWith(
                  fontWeight: FontWeight.w600,
                  color: context.colors.secondary,
                ),
              ),
      ),
    );
  }
}
