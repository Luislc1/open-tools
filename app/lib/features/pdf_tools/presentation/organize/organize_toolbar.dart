import 'package:material_ui/material_ui.dart';

import '../../../../core/module/tool_module.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/line_icon.dart';
import '../../../../shared/widgets/pressable.dart';
import 'organize_icons.dart';

/// As ações das páginas escolhidas, em duas linhas de três. Sem valor, a ação
/// fica desligada.
class OrganizeToolbar extends StatelessWidget {
  const OrganizeToolbar({
    super.key,
    this.onEarlier,
    this.onLater,
    this.onRotateLeft,
    this.onRotateRight,
    this.onDelete,
    this.onExtract,
  });

  final VoidCallback? onEarlier;
  final VoidCallback? onLater;
  final VoidCallback? onRotateLeft;
  final VoidCallback? onRotateRight;
  final VoidCallback? onDelete;
  final VoidCallback? onExtract;

  static const _gap = 8.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget row(List<Widget> buttons) => IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: _gap,
        children: [for (final button in buttons) Expanded(child: button)],
      ),
    );
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: l10n.pdfOrganizeTools,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: _gap,
        children: [
          row([
            _Tool(
              icon: earlierIcon,
              text: l10n.pdfOrganizeEarlier,
              label: l10n.pdfOrganizeMoveEarlier,
              onTap: onEarlier,
            ),
            _Tool(
              icon: rotateLeftIcon,
              text: l10n.pdfOrganizeRotate,
              label: l10n.pdfOrganizeRotateLeft,
              onTap: onRotateLeft,
            ),
            _Tool(
              icon: deleteIcon,
              text: l10n.pdfOrganizeDelete,
              label: l10n.pdfOrganizeDelete,
              onTap: onDelete,
            ),
          ]),
          row([
            _Tool(
              icon: laterIcon,
              text: l10n.pdfOrganizeLater,
              label: l10n.pdfOrganizeMoveLater,
              onTap: onLater,
            ),
            _Tool(
              icon: rotateRightIcon,
              text: l10n.pdfOrganizeRotate,
              label: l10n.pdfOrganizeRotateRight,
              onTap: onRotateRight,
            ),
            _Tool(
              icon: extractIcon,
              text: l10n.pdfOrganizeExtract,
              label: l10n.pdfOrganizeExtract,
              onTap: onExtract,
            ),
          ]),
        ],
      ),
    );
  }
}

class _Tool extends StatelessWidget {
  const _Tool({
    required this.icon,
    required this.text,
    required this.label,
    required this.onTap,
  });

  final ToolIcon icon;

  /// O que se lê no botão.
  final String text;

  /// O que o VoiceOver diz.
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final enabled = onTap != null;
    final color = enabled ? colors.ink : colors.secondary;
    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: Pressable(
        color: enabled ? colors.background : colors.disabled,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          side: enabled ? BorderSide(color: colors.control) : BorderSide.none,
        ),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.buttonHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 3,
              children: [
                LineIcon(icon, color: color),
                Text(
                  text,
                  textAlign: TextAlign.center,
                  style: AppText.shortcut.copyWith(color: color),
                  // O rótulo para em 150%, como na barra.
                  textScaler: MediaQuery.textScalerOf(context)
                      .clamp(maxScaleFactor: AppTextScale.large),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
