import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'pressable.dart';

/// A ação de contorno, como "Manter" e "Escolher imagem". Ocupa a largura
/// disponível; a margem é de quem usa.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          color: colors.background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.control),
            side: BorderSide(
              color: colors.control,
              width: AppSizes.outlineBorder,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Pressable(
            onTap: onPressed,
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(
                minHeight: AppSizes.buttonHeight,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              // `heightFactor` para não esticar quando a altura é livre.
              child: Center(
                heightFactor: 1,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: AppText.button.copyWith(color: colors.ink),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
