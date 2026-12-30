import 'package:material_ui/material_ui.dart';

import '../../shared/theme/tokens.dart';

/// Troca a cor da placa para o que está abaixo: cada ferramenta tem a sua. Sem
/// [color], fica a do tema.
class PlateColor extends StatelessWidget {
  const PlateColor({super.key, required this.color, required this.child});

  final Color? color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final color = this.color;
    if (color == null) return child;
    final colors = context.colors;
    return Theme(
      data: Theme.of(context).copyWith(
        extensions: [
          AppColors(
            background: colors.background,
            ink: colors.ink,
            secondary: colors.secondary,
            line: colors.line,
            control: colors.control,
            soft: colors.soft,
            error: colors.error,
            plate: color,
            pdfPlate: colors.pdfPlate,
            scannerPlate: colors.scannerPlate,
            onPlate: colors.onPlate,
            shortcut: colors.shortcut,
            onShortcut: colors.onShortcut,
            disabled: colors.disabled,
            glass: colors.glass,
            opaqueBar: colors.opaqueBar,
          ),
        ],
      ),
      child: child,
    );
  }
}
