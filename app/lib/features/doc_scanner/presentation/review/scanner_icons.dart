import '../../../../core/module/tool_module.dart';

/// `docs/design/icones/camera.svg`.
const cameraIcon = ToolIcon([
  IconPath(
    'M3 9.5A2.5 2.5 0 0 1 5.5 7h2l1.6-2.5h5.8L16.5 7h2A2.5 2.5 0 0 1 21 9.5'
    'v8a2.5 2.5 0 0 1-2.5 2.5h-13A2.5 2.5 0 0 1 3 17.5z',
  ),
  IconCircle(12, 13.2, 3.6),
]);

/// `docs/design/icones/camera-indisponivel.svg`.
const cameraOffIcon = ToolIcon([
  IconPath(
    'M3 9.5A2.5 2.5 0 0 1 5.5 7h2l1.6-2.5h5.8L16.5 7h2A2.5 2.5 0 0 1 21 9.5'
    'v8a2.5 2.5 0 0 1-2.5 2.5h-13A2.5 2.5 0 0 1 3 17.5zM4 4l16 16',
  ),
]);

/// `docs/design/icones/fotos.svg`.
const photosIcon = ToolIcon([
  IconRect(6.5, 7, 14.5, 13, 2.5),
  IconPath(
    'M3 15.5V6a2.5 2.5 0 0 1 2.5-2.5H16'
    'M6.9 18.4l3.9-3.9 2.6 2.4 2.3-2.2 4.5 3.9',
  ),
  IconCircle(11, 11.2, 0.9, filled: true),
]);

/// `docs/design/icones/cantos.svg`.
const cornersIcon = ToolIcon([
  IconPath('M7 5l11.5 1.5L20 19 5 17.5z'),
  IconCircle(7, 5, 2.1, filled: true),
  IconCircle(18.5, 6.5, 2.1, filled: true),
  IconCircle(20, 19, 2.1, filled: true),
  IconCircle(5, 17.5, 2.1, filled: true),
]);

/// `docs/design/icones/girar.svg`.
const rotateIcon = ToolIcon([
  IconPath('M19.3 9.6a7.8 7.8 0 1 0 .5 4.4M20 4.6v5h-5'),
]);

/// `docs/design/icones/apagar.svg`.
const deleteIcon = ToolIcon([
  IconPath(
    'M4.5 7h15M9.5 7V4.6h5V7M6.8 7l.8 12.1a2 2 0 0 0 2 1.9h4.8'
    'a2 2 0 0 0 2-1.9l.8-12.1M10.3 11v6M13.7 11v6',
  ),
]);

/// `docs/design/icones/desfazer.svg`.
const undoIcon = ToolIcon([
  IconPath('M8.5 5L4 9.5L8.5 14M4 9.5h10a5.5 5.5 0 0 1 0 11h-3'),
]);
