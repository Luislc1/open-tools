import 'package:material_ui/material_ui.dart';

import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/tool_header.dart';

/// O cabeçalho das telas do digitalizador, na cor da placa dele, mesmo quando a
/// tela é aberta fora da rota do módulo.
class ScannerHeader extends StatelessWidget {
  const ScannerHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final scanner = AppColors(
      background: colors.background,
      ink: colors.ink,
      secondary: colors.secondary,
      line: colors.line,
      control: colors.control,
      soft: colors.soft,
      error: colors.error,
      plate: colors.scannerPlate,
      pdfPlate: colors.pdfPlate,
      scannerPlate: colors.scannerPlate,
      onPlate: colors.onPlate,
      shortcut: colors.shortcut,
      onShortcut: colors.onShortcut,
      disabled: colors.disabled,
      glass: colors.glass,
      opaqueBar: colors.opaqueBar,
    );
    return Theme(
      data: Theme.of(context).copyWith(extensions: [scanner]),
      child: ToolHeader(title: title),
    );
  }
}
