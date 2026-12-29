import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/theme/tokens.dart';

/// Tema branco para [Brightness.light] e preto para [Brightness.dark].
ThemeData buildAppTheme(Brightness brightness) {
  final colors = brightness == Brightness.light
      ? AppColors.light
      : AppColors.dark;
  return ThemeData(
    brightness: brightness,
    fontFamily: AppText.family,
    scaffoldBackgroundColor: colors.background,
    canvasColor: colors.background,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: colors.ink,
      onPrimary: colors.background,
      secondary: colors.ink,
      onSecondary: colors.background,
      error: colors.error,
      onError: colors.background,
      surface: colors.background,
      onSurface: colors.ink,
      onSurfaceVariant: colors.secondary,
      outline: colors.control,
      outlineVariant: colors.line,
      surfaceTint: Colors.transparent,
    ),
    textTheme: TextTheme(
      bodyLarge: AppText.body.copyWith(color: colors.ink),
      bodyMedium: AppText.body.copyWith(color: colors.ink),
    ),
    // O desenho não tem ondulação.
    splashFactory: NoSplash.splashFactory,
    highlightColor: colors.ink.withValues(alpha: 0.08),
    dividerTheme: DividerThemeData(
      color: colors.line,
      thickness: AppSizes.divider,
      space: AppSizes.divider,
    ),
    // Ação em texto: "Apagar tudo", "Mostrar", "Trocar imagem".
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: colors.ink,
        textStyle: AppText.bodyStrong.copyWith(
          decoration: TextDecoration.underline,
        ),
        padding: EdgeInsets.zero,
        minimumSize: const Size.square(AppSizes.minTouch),
        shape: const RoundedRectangleBorder(),
      ),
    ),
    extensions: [colors],
  );
}

/// Ícones da barra de status do iOS legíveis sobre o fundo do tema, já que as
/// telas não usam `AppBar`.
SystemUiOverlayStyle systemOverlayFor(Brightness brightness) =>
    brightness == Brightness.light
    ? SystemUiOverlayStyle.dark
    : SystemUiOverlayStyle.light;
