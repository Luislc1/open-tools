import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';

/// Ferramenta ainda sem módulo: aparece no menu, mas não abre.
final class PlannedTool {
  const PlannedTool({required this.id, required this.icon, required this.name});

  /// O módulo que tiver este `id` ocupa o lugar do item.
  final String id;
  final IconData icon;
  final String Function(AppLocalizations l10n) name;
}

final plannedTools = <PlannedTool>[
  PlannedTool(id: 'qr', icon: Icons.qr_code, name: (l) => l.toolQrCode),
  PlannedTool(id: 'pdf', icon: Icons.picture_as_pdf, name: (l) => l.toolPdf),
  PlannedTool(
    id: 'scanner',
    icon: Icons.document_scanner,
    name: (l) => l.toolScanner,
  ),
  PlannedTool(id: 'image', icon: Icons.image, name: (l) => l.toolImage),
  PlannedTool(id: 'text', icon: Icons.text_fields, name: (l) => l.toolText),
  PlannedTool(
    id: 'calculator',
    icon: Icons.calculate,
    name: (l) => l.toolCalculators,
  ),
  PlannedTool(id: 'units', icon: Icons.straighten, name: (l) => l.toolUnits),
  PlannedTool(
    id: 'generators',
    icon: Icons.auto_awesome,
    name: (l) => l.toolGenerators,
  ),
  PlannedTool(id: 'developer', icon: Icons.code, name: (l) => l.toolDeveloper),
];
