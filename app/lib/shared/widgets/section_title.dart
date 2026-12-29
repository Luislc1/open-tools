import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Título de um grupo de conteúdo, como "Hoje", "Tema" e "Formato".
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.top = 22, this.bottom = 10});

  final String title;

  /// Espaço acima e abaixo. O padrão é o do Histórico e do Perfil.
  final double top;
  final double bottom;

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
        child: Text(
          title,
          style: AppText.support.copyWith(color: context.colors.secondary),
        ),
      ),
    );
  }
}
