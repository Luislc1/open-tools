import 'package:material_ui/material_ui.dart';

import '../../../../shared/theme/tokens.dart';

/// Cursor de um canal de 0 a 255: o trilho mostra a cor que cada posição dá, e
/// o cursor é um anel.
class ChannelSlider extends StatelessWidget {
  const ChannelSlider({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    required this.from,
    required this.to,
  });

  /// O nome do canal, para o VoiceOver.
  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  /// A cor atual com este canal em 0 e em 255.
  final Color from;
  final Color to;

  /// Quanto o toque passa, de cada lado, das pontas do trilho desenhado: o
  /// que o anel precisa para ter 48 de área também em 0 e em 255.
  static const overhang = (AppSizes.minTouch - AppSizes.channelThumb) / 2;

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
                trackShape: _GradientTrack(from, to),
                // O contorno do trilho.
                activeTrackColor: colors.control,
                inactiveTrackColor: colors.control,
                thumbShape: const _RingThumb(),
                thumbColor: colors.ink,
                disabledThumbColor: colors.background,
                // O miolo do anel.
                secondaryActiveTrackColor: colors.background,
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

/// O centro do anel anda meio toque para dentro da área do [Slider], e o
/// trilho desenhado acaba onde o anel encosta, em 0 e em 255.
class _GradientTrack extends RectangularSliderTrackShape {
  const _GradientTrack(this.from, this.to);

  final Color from;
  final Color to;

  /// O caminho do centro do anel, que o [Slider] também usa para ler o toque.
  @override
  Rect getPreferredRect({
    required RenderBox parentBox,
    Offset offset = Offset.zero,
    required SliderThemeData sliderTheme,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) => Rect.fromLTWH(
    offset.dx + AppSizes.minTouch / 2,
    offset.dy + (parentBox.size.height - AppSizes.channelTrack) / 2,
    parentBox.size.width - AppSizes.minTouch,
    AppSizes.channelTrack,
  );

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
    final path = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
    );
    final track = Rect.fromLTRB(
      path.left - AppSizes.channelThumb / 2,
      path.top,
      path.right + AppSizes.channelThumb / 2,
      path.bottom,
    );
    final shape = RRect.fromRectAndRadius(
      track,
      const Radius.circular(AppSizes.channelTrack / 2),
    );
    context.canvas
      ..drawRRect(
        shape,
        Paint()
          ..shader = LinearGradient(colors: [from, to]).createShader(track),
      )
      // Separa do fundo a ponta que tem a mesma cor dele.
      ..drawRRect(
        shape.deflate(AppSizes.controlBorder / 2),
        Paint()
          ..color = sliderTheme.activeTrackColor!
          ..style = PaintingStyle.stroke
          ..strokeWidth = AppSizes.controlBorder,
      );
  }
}

class _RingThumb extends SliderComponentShape {
  const _RingThumb();

  static const _border = 3.0;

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
    const radius = AppSizes.channelThumb / 2;
    context.canvas
      ..drawCircle(center, radius, Paint()..color = sliderTheme.thumbColor!)
      ..drawCircle(
        center,
        radius - _border,
        Paint()..color = sliderTheme.secondaryActiveTrackColor!,
      );
  }
}
