import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Os estilos de [AppText] guardam o espaçamento entre letras em pontos, para o
/// tamanho original. No desenho ele é proporcional à fonte, e o Flutter amplia
/// a fonte mas não o espaçamento. Este é o único lugar que faz o ajuste.
TextStyle scaledStyle(TextStyle style, TextScaler scaler) {
  final size = style.fontSize!;
  return style.copyWith(
    letterSpacing: (style.letterSpacing ?? 0) * scaler.scale(size) / size,
  );
}

/// Texto com um estilo de [AppText] que tem espaçamento entre letras. Amplia
/// até [maxScale], com o espaçamento na mesma proporção.
class ScaledText extends StatelessWidget {
  const ScaledText(
    this.data, {
    super.key,
    required this.style,
    this.maxScale = AppTextScale.max,
  });

  final String data;
  final TextStyle style;
  final double maxScale;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: maxScale);
    return Text(data, style: scaledStyle(style, scaler), textScaler: scaler);
  }
}
