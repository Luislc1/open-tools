import '../../core/module/tool_module.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/line_icon.dart';

/// Ferramenta ainda sem módulo: aparece no menu, mas não abre.
final class PlannedTool {
  const PlannedTool({required this.id, required this.icon, required this.name});

  /// O módulo que tiver este `id` ocupa o lugar do item.
  final String id;
  final ToolIcon icon;
  final String Function(AppLocalizations l10n) name;
}

/// O menu aprovado, nesta ordem.
final plannedTools = <PlannedTool>[
  PlannedTool(id: 'qr', icon: LineIcons.qrCode, name: (l) => l.toolQrCode),
  PlannedTool(id: 'pdf', icon: LineIcons.pdf, name: (l) => l.toolPdf),
  PlannedTool(
    id: 'scanner',
    icon: LineIcons.scanner,
    name: (l) => l.toolScanner,
  ),
  PlannedTool(id: 'image', icon: LineIcons.image, name: (l) => l.toolImage),
  PlannedTool(
    id: 'converter',
    icon: LineIcons.converter,
    name: (l) => l.toolConverter,
  ),
  PlannedTool(id: 'media', icon: LineIcons.media, name: (l) => l.toolMedia),
  PlannedTool(id: 'text', icon: LineIcons.texts, name: (l) => l.toolText),
  PlannedTool(
    id: 'calculator',
    icon: LineIcons.calculator,
    name: (l) => l.toolCalculators,
  ),
];
