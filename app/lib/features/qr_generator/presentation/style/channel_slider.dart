import 'package:material_ui/material_ui.dart';

import '../../../../shared/theme/tokens.dart';

/// Cursor de um canal de 0 a 255: trilho fino e cursor quadrado, como no
/// desenho.
class ChannelSlider extends StatelessWidget {
  const ChannelSlider({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  /// O nome do canal, para o VoiceOver.
  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MergeSemantics(
      child: Semantics(
        label: label,
        child: SizedBox(
          height: AppSizes.minTouch,
          // O Slider pendura o balão do valor no Overlay mais próximo. Sem um
          // só dele, o balão vai para o da navegação e, ao abrir a rota, é
          // anunciado ao iOS antes do cursor: o motor então apaga a raiz da
          // árvore e o VoiceOver fica sem nada para ler.
          child: Overlay.wrap(
            clipBehavior: Clip.none,
            child: SliderTheme(
              data: SliderThemeData(
                trackHeight: AppSizes.channelTrack,
                trackShape: const _LineTrack(),
                activeTrackColor: colors.control,
                inactiveTrackColor: colors.control,
                thumbShape: const _SquareThumb(),
                thumbColor: colors.ink,
                overlayShape: SliderComponentShape.noOverlay,
                padding: EdgeInsets.zero,
              ),
              child: Slider(
                value: value.toDouble(),
                max: 255,
                semanticFormatterCallback: (value) => '${value.round()}',
                onChanged: (value) => onChanged(value.round()),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// O trilho vai de ponta a ponta; o cursor para antes, sem sair dele.
class _LineTrack extends RectangularSliderTrackShape {
  const _LineTrack();

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required TextDirection textDirection,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isDiscrete = false,
    bool isEnabled = false,
  }) {
    context.canvas.drawRect(
      Rect.fromLTWH(
        offset.dx,
        offset.dy + (parentBox.size.height - AppSizes.channelTrack) / 2,
        parentBox.size.width,
        AppSizes.channelTrack,
      ),
      Paint()..color = sliderTheme.activeTrackColor!,
    );
  }
}

class _SquareThumb extends SliderComponentShape {
  const _SquareThumb();

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      const Size.square(AppSizes.channelThumb);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    context.canvas.drawRect(
      Rect.fromCenter(
        center: center,
        width: AppSizes.channelThumb,
        height: AppSizes.channelThumb,
      ),
      Paint()..color = sliderTheme.thumbColor!,
    );
  }
}
