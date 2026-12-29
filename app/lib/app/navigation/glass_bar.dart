import 'dart:math';
import 'dart:ui';

import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:material_ui/material_ui.dart';

import '../../core/module/tool_module.dart';
import '../../shared/theme/motion.dart';
import '../../shared/theme/tokens.dart';
import '../../shared/widgets/line_icon.dart';

/// Um item da barra.
final class GlassBarItem {
  const GlassBarItem({required this.label, required this.icon});

  final String label;

  /// Fica cheio no item atual.
  final ToolIcon icon;
}

/// A barra de navegação de vidro, que flutua sobre o conteúdo. Com "Aumentar
/// Contraste" fica opaca, sem desfoque nem sombra.
class GlassBar extends StatelessWidget {
  const GlassBar({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelected,
  });

  final List<GlassBarItem> items;
  final int selected;
  final ValueChanged<int> onSelected;

  static const markerKey = ValueKey('glass-bar-marker');

  /// Distância entre a barra e a base da tela.
  static double bottomOf(BuildContext context) => max(
    AppBarGlass.minBottom,
    MediaQuery.viewPaddingOf(context).bottom - AppBarGlass.safeAreaOffset,
  );

  /// Folga no fim da rolagem para o conteúdo não ficar atrás da barra.
  static double scrollSlackOf(BuildContext context) {
    final slack = AppTextScale.of(context) >= AppTextScale.singleColumn
        ? AppBarGlass.largeTextScrollSlack
        : AppBarGlass.scrollSlack;
    return slack + bottomOf(context) - AppBarGlass.designBottom;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final opaque = MediaQuery.highContrastOf(context);
    final glass = opaque ? colors.opaqueBar : colors.glass;
    final side = AppTextScale.of(context) >= AppTextScale.singleColumn
        ? AppBarGlass.narrowSideMargin
        : AppBarGlass.sideMargin;
    final radius = BorderRadius.circular(AppBarGlass.radius);
    final safe = MediaQuery.viewPaddingOf(context);

    final motion = reduceMotionOf(context)
        ? Duration.zero
        : AppMotion.barMarker;

    Widget bar = Container(
      constraints: const BoxConstraints(minHeight: AppBarGlass.height),
      padding: const EdgeInsets.all(AppBarGlass.padding),
      decoration: BoxDecoration(
        color: glass.tint,
        borderRadius: radius,
        border: Border.all(color: glass.border, width: AppBarGlass.borderWidth),
      ),
      child: Stack(
        children: [
          // A marca do item atual, que corre até o novo. A tela troca na hora.
          Positioned.fill(
            child: AnimatedAlign(
              duration: motion,
              curve: AppMotion.barMarkerCurve,
              alignment: Alignment(
                items.length < 2 ? 0 : 2 * selected / (items.length - 1) - 1,
                0,
              ),
              child: FractionallySizedBox(
                widthFactor: 1 / items.length,
                heightFactor: 1,
                child: DecoratedBox(
                  key: GlassBar.markerKey,
                  decoration: BoxDecoration(
                    color: glass.selected,
                    borderRadius: BorderRadius.circular(AppBarGlass.itemRadius),
                  ),
                ),
              ),
            ),
          ),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, item) in items.indexed)
                  Expanded(
                    child: _Item(
                      item,
                      selected: index == selected,
                      marker: glass.selected,
                      onMarker: glass.onSelected,
                      motion: motion,
                      onTap: () => onSelected(index),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    if (!opaque) {
      bar = ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          // Primeiro desfoca, depois satura, como no desenho.
          filter: ImageFilter.compose(
            outer: const ColorFilter.matrix(AppBarGlass.saturation),
            inner: ImageFilter.blur(
              sigmaX: AppBarGlass.blurSigma,
              sigmaY: AppBarGlass.blurSigma,
              tileMode: TileMode.mirror,
            ),
          ),
          child: bar,
        ),
      );
    }

    return Padding(
      // Em paisagem, a margem conta a partir da área segura dos lados.
      padding: EdgeInsets.fromLTRB(
        safe.left + side,
        0,
        safe.right + side,
        bottomOf(context),
      ),
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        // O InkWell dos itens precisa de um Material.
        child: Material(
          type: MaterialType.transparency,
          child: CustomPaint(
            painter: _ShadowPainter(glass.shadows),
            child: bar,
          ),
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item(
    this.item, {
    required this.selected,
    required this.marker,
    required this.onMarker,
    required this.motion,
    required this.onTap,
  });

  final GlassBarItem item;
  final bool selected;
  final Color marker;
  final Color onMarker;
  final Duration motion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppBarGlass.itemRadius);
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppBarGlass.itemHeight,
              ),
              // A cor acompanha a marca, para o item não sumir no caminho.
              child: TweenAnimationBuilder<Color?>(
                duration: motion,
                curve: AppMotion.barMarkerCurve,
                tween: ColorTween(
                  end: selected ? onMarker : context.colors.ink,
                ),
                builder: (context, color, _) => _content(context, color!),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, Color color) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: AppBarGlass.iconGap,
      children: [
        LineIcon(
          item.icon,
          color: color,
          size: AppBarGlass.icon,
          fill: selected ? marker : null,
        ),
        // Em tela estreita com fonte grande, o rótulo passa um pouco do item,
        // centralizado, em vez de encolher ou ser cortado.
        OverflowBox(
          maxWidth: double.infinity,
          fit: OverflowBoxFit.deferToChild,
          child: Text(
            item.label,
            style: AppText.bar.copyWith(color: color),
            maxLines: 1,
            textScaler: MediaQuery.textScalerOf(context)
                .clamp(maxScaleFactor: AppTextScale.large),
          ),
        ),
      ],
    );
  }
}

/// Sombra só do lado de fora. Uma sombra comum também pintaria por baixo do
/// vidro e escureceria a tinta, mudando o contraste calculado no desenho.
class _ShadowPainter extends CustomPainter {
  const _ShadowPainter(this.shadows);

  final List<BoxShadow> shadows;

  @override
  void paint(Canvas canvas, Size size) {
    if (shadows.isEmpty) return;
    final shape = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(AppBarGlass.radius),
    );
    canvas.save();
    canvas.clipPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect((Offset.zero & size).inflate(100))
        ..addRRect(shape),
    );
    for (final shadow in shadows) {
      canvas.drawRRect(
        shape.shift(shadow.offset).inflate(shadow.spreadRadius),
        Paint()
          ..color = shadow.color
          // No CSS do desenho o desvio é metade do raio do desfoque.
          ..maskFilter = shadow.blurRadius > 0
              ? MaskFilter.blur(BlurStyle.normal, shadow.blurRadius / 2)
              : null,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ShadowPainter old) => old.shadows != shadows;
}
