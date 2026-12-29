import 'package:flutter/widgets.dart';

/// Se as animações devem parar: "Remover animações" no Android, que chega em
/// `disableAnimations`, ou "Reduzir Movimento" no iOS, que chega em
/// `reduceMotion`. Quem anima pergunta só aqui, e é redesenhado quando a
/// pessoa muda o ajuste com o app aberto.
bool reduceMotionOf(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context) ||
    MediaQuery.reduceMotionOf(context);
