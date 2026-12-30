import '../../../../core/module/tool_module.dart';

/// `docs/design/icones/girar.svg`.
const rotateRightIcon = ToolIcon([
  IconPath('M19.3 9.6a7.8 7.8 0 1 0 .5 4.4M20 4.6v5h-5'),
]);

/// O de girar, espelhado.
const rotateLeftIcon = ToolIcon([
  IconPath('M4.7 9.6a7.8 7.8 0 1 1-.5 4.4M4 4.6v5h5'),
]);

/// `docs/design/icones/apagar.svg`.
const deleteIcon = ToolIcon([
  IconPath(
    'M4.5 7h15M9.5 7V4.6h5V7M6.8 7l.8 12.1a2 2 0 0 0 2 1.9h4.8'
    'a2 2 0 0 0 2-1.9l.8-12.1M10.3 11v6M13.7 11v6',
  ),
]);

/// `docs/design/icones/extrair.svg`.
const extractIcon = ToolIcon([
  IconPath(
    'M11 4H7.5A2.5 2.5 0 0 0 5 6.5v11A2.5 2.5 0 0 0 7.5 20h9'
    'a2.5 2.5 0 0 0 2.5-2.5V13M14 4h6v6M20 4l-8 8',
  ),
]);

/// `docs/design/icones/desfazer.svg`.
const undoIcon = ToolIcon([
  IconPath('M8.5 5L4 9.5L8.5 14M4 9.5h10a5.5 5.5 0 0 1 0 11h-3'),
]);

/// Mover para antes e para depois: o P-01 só prevê arrastar.
const earlierIcon = ToolIcon([IconPath('M19 12H5M11 6l-6 6 6 6')]);
const laterIcon = ToolIcon([IconPath('M5 12h14M13 6l6 6-6 6')]);
