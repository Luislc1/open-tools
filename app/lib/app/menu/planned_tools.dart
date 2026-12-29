import '../../core/module/tool_module.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/theme/tokens.dart';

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
  PlannedTool(
    id: 'qr',
    icon: const ToolIcon(AppGrids.qrCode),
    name: (l) => l.toolQrCode,
  ),
  PlannedTool(
    id: 'pdf',
    icon: const ToolIcon(AppGrids.pdf),
    name: (l) => l.toolPdf,
  ),
  PlannedTool(
    id: 'scanner',
    icon: const ToolIcon(AppGrids.scanner),
    name: (l) => l.toolScanner,
  ),
  PlannedTool(
    id: 'image',
    icon: const ToolIcon(AppGrids.image),
    name: (l) => l.toolImage,
  ),
  PlannedTool(
    id: 'converter',
    icon: const ToolIcon(AppGrids.converter),
    name: (l) => l.toolConverter,
  ),
  PlannedTool(
    id: 'media',
    icon: const ToolIcon(AppGrids.media),
    name: (l) => l.toolMedia,
  ),
  PlannedTool(
    id: 'text',
    icon: const ToolIcon(AppGrids.text),
    name: (l) => l.toolText,
  ),
  PlannedTool(
    id: 'calculator',
    icon: const ToolIcon(AppGrids.calculator),
    name: (l) => l.toolCalculators,
  ),
];
