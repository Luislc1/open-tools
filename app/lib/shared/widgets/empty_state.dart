import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'pixel_grid.dart';

/// Os três cantos de um QR Code, na grade de 33 módulos do desenho.
final List<String> _finderCorners = _buildFinderCorners();

List<String> _buildFinderCorners() {
  const corners = [(2, 2), (24, 2), (2, 24)];
  bool painted(int x, int y) => corners.any((corner) {
    final dx = x - corner.$1, dy = y - corner.$2;
    if (dx < 0 || dx > 6 || dy < 0 || dy > 6) return false;
    final border = dx == 0 || dx == 6 || dy == 0 || dy == 6;
    return border || (dx >= 2 && dx <= 4 && dy >= 2 && dy <= 4);
  });
  return [
    for (var y = 0; y < 33; y++)
      [for (var x = 0; x < 33; x++) painted(x, y) ? '#' : '.'].join(),
  ];
}

/// Tela sem conteúdo: desenho, título, explicação e uma ação. Vai dentro de uma
/// área com rolagem.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.title, this.message, this.action});

  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.screenMargin,
        40,
        AppSizes.screenMargin,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PixelGrid(
            _finderCorners,
            size: AppSizes.emptyIllustration,
            color: colors.control,
          ),
          const SizedBox(height: 24),
          MediaQuery.withClampedTextScaling(
            maxScaleFactor: AppTextScale.large,
            child: Text(title, style: AppText.headline),
          ),
          if (message != null) ...[
            const SizedBox(height: 6),
            Text(
              message!,
              style: AppText.support.copyWith(color: colors.secondary),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 24), action!],
        ],
      ),
    );
  }
}
