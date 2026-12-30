/// Os valores de docs/design/tokens.json, em um só lugar.
///
/// Ficam em `shared/` porque os componentes e os módulos também os usam, e
/// nenhum dos dois pode importar `app/`. O tema é montado em `app/theme/`.
library;

import 'package:material_ui/material_ui.dart';

/// Cores de um tema. Leia na tela com `context.colors`.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.ink,
    required this.secondary,
    required this.line,
    required this.control,
    required this.soft,
    required this.error,
    required this.plate,
    required this.pdfPlate,
    required this.scannerPlate,
    required this.onPlate,
    required this.shortcut,
    required this.onShortcut,
    required this.disabled,
    required this.glass,
    required this.opaqueBar,
  });

  static const light = AppColors(
    background: Color(0xFFFFFFFF),
    ink: Color(0xFF121416),
    secondary: Color(0xFF5B6168),
    line: Color(0xFFE1E4E7),
    control: Color(0xFF7C838B),
    soft: Color(0xFFF1F2F4),
    error: Color(0xFFC4001A),
    plate: Color(0xFF0047AB),
    pdfPlate: Color(0xFF00663A),
    scannerPlate: Color(0xFF7E2A72),
    onPlate: Color(0xFFFFFFFF),
    shortcut: Color(0xFFFFFFFF),
    onShortcut: Color(0xFF121416),
    disabled: Color(0xFFE4E6E8),
    glass: GlassColors(
      tint: Color(0x9EFFFFFF),
      border: Color(0xE6FFFFFF),
      selected: Color(0xFF121416),
      onSelected: Color(0xFFFFFFFF),
      shadows: [
        BoxShadow(
          color: Color(0x38000000),
          offset: Offset(0, 10),
          blurRadius: 30,
          spreadRadius: 0,
        ),
        BoxShadow(
          color: Color(0x24000000),
          offset: Offset(0, 0),
          blurRadius: 0,
          spreadRadius: 0.5,
        ),
      ],
    ),
    opaqueBar: GlassColors(
      tint: Color(0xFFFFFFFF),
      border: Color(0xFF121416),
      selected: Color(0xFF121416),
      onSelected: Color(0xFFFFFFFF),
      shadows: [],
    ),
  );

  static const dark = AppColors(
    background: Color(0xFF000000),
    ink: Color(0xFFFFFFFF),
    secondary: Color(0xFFA3A9B0),
    line: Color(0xFF2B2E32),
    control: Color(0xFF7F868E),
    soft: Color(0xFF1B1D20),
    error: Color(0xFFFF7A7A),
    plate: Color(0xFF1F62D0),
    pdfPlate: Color(0xFF1B7A43),
    scannerPlate: Color(0xFFA0338E),
    onPlate: Color(0xFFFFFFFF),
    shortcut: Color(0xFFFFFFFF),
    onShortcut: Color(0xFF121416),
    disabled: Color(0xFF26292D),
    glass: GlassColors(
      tint: Color(0xC21E1E1E),
      border: Color(0x47FFFFFF),
      selected: Color(0xFFFFFFFF),
      onSelected: Color(0xFF000000),
      shadows: [
        BoxShadow(
          color: Color(0x99000000),
          offset: Offset(0, 10),
          blurRadius: 30,
          spreadRadius: 0,
        ),
      ],
    ),
    opaqueBar: GlassColors(
      tint: Color(0xFF000000),
      border: Color(0xFFFFFFFF),
      selected: Color(0xFFFFFFFF),
      onSelected: Color(0xFF000000),
      shadows: [],
    ),
  );

  /// Fundo da tela.
  final Color background;

  /// Texto, ícone, botão e escolha atual.
  final Color ink;

  /// Rótulo, apoio e "Em breve".
  final Color secondary;

  /// Só separa conteúdo.
  final Color line;

  /// Borda de campo e de opção.
  final Color control;

  /// Faixa de aviso.
  final Color soft;

  final Color error;

  /// A cor da ferramenta: placa do início e cabeçalho.
  final Color plate;

  /// A cor do PDF: placa do início e cabeçalho.
  final Color pdfPlate;

  /// A cor do digitalizador: placa do início e cabeçalho.
  final Color scannerPlate;

  /// Texto e filete sobre a placa.
  final Color onPlate;

  /// Atalho e botão dentro da placa.
  final Color shortcut;

  final Color onShortcut;

  /// Fundo do botão desligado.
  final Color disabled;

  /// Barra de navegação.
  final GlassColors glass;

  /// Barra com "Aumentar Contraste".
  final GlassColors opaqueBar;

  // Os dois temas são fixos: não há cópia com outros valores nem mistura.
  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

@immutable
class GlassColors {
  const GlassColors({
    required this.tint,
    required this.border,
    required this.selected,
    required this.onSelected,
    required this.shadows,
  });

  final Color tint;
  final Color border;

  /// A marca do item atual e o que vai sobre ela.
  final Color selected;
  final Color onSelected;
  final List<BoxShadow> shadows;
}

extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}

/// Estilos sem cor. O uso de cada um está em tokens.json.
abstract final class AppText {
  static const family = 'Barlow';

  /// Só para títulos e nomes.
  static const condensed = 'Barlow Condensed';

  static const title = TextStyle(
    fontFamily: condensed,
    fontSize: 40,
    fontWeight: FontWeight.w700,
    height: 1.05,
    letterSpacing: -0.4,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static const brand = TextStyle(
    fontFamily: condensed,
    fontSize: 40,
    fontWeight: FontWeight.w700,
    height: 1.05,
    letterSpacing: -0.4,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static const plate = TextStyle(
    fontFamily: condensed,
    fontSize: 34,
    fontWeight: FontWeight.w700,
    height: 1.05,
    letterSpacing: -0.34,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static const header = TextStyle(
    fontFamily: condensed,
    fontSize: 30,
    fontWeight: FontWeight.w700,
    height: 1.05,
    letterSpacing: -0.3,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static const headline = TextStyle(
    fontFamily: condensed,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.05,
    letterSpacing: -0.28,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static const tool = TextStyle(
    fontFamily: condensed,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    height: 1.05,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static const button = TextStyle(
    fontFamily: family,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static const item = TextStyle(
    fontFamily: family,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    height: 1.25,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static const body = TextStyle(
    fontFamily: family,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.3,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static const bodyStrong = TextStyle(
    fontFamily: family,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static const shortcut = TextStyle(
    fontFamily: family,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 1.15,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static const support = TextStyle(
    fontFamily: family,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.35,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static const bar = TextStyle(
    fontFamily: family,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );
}

/// Até onde cada texto amplia.
abstract final class AppTextScale {
  /// Teto do app inteiro.
  static const max = 2.0;

  /// Textos de 28 ou mais e o rótulo da barra.
  static const large = 1.5;

  /// A partir daqui a fonte é tratada como grande: cabeçalho mais alto, ícones
  /// maiores e o que estava lado a lado desce.
  static const singleColumn = 1.5;

  /// Quanto o texto está ampliado, medido no corpo do texto.
  static double of(BuildContext context) {
    final size = AppText.body.fontSize!;
    return MediaQuery.textScalerOf(context).scale(size) / size;
  }
}

abstract final class AppRadii {
  static const plate = 14.0;
  static const thread = 9.0;
  static const control = 10.0;
  static const swatch = 6.0;
}

abstract final class AppSizes {
  static const screenMargin = 20.0;
  static const minTouch = 48.0;

  static const divider = 1.0;
  static const controlBorder = 1.0;
  static const currentBorder = 2.5;
  static const errorBorder = 2.5;
  static const outlineBorder = 1.5;
  static const dashedBorder = 2.0;
  static const iconStroke = 2.2;

  static const icon = 24.0;

  /// Ícone de atalho, opção e item, com fonte grande.
  static const largeIcon = 34.0;

  static const fieldHeight = 48.0;
  static const choiceHeight = 48.0;

  /// Opção com o ícone acima do nome.
  static const iconChoiceHeight = 56.0;
  static const choiceGap = 8.0;
  static const fieldGap = 12.0;
  static const buttonHeight = 56.0;
  static const listRowHeight = 52.0;
  static const comingSoonHeight = 52.0;

  static const channelRow = 52.0;
  static const channelTrack = 10.0;
  static const channelThumb = 28.0;

  /// Amostra ao lado do HEX.
  static const colorSwatch = 48.0;

  /// A prévia do código ocupa o que sobra, entre o mínimo e o máximo.
  static const qrPreviewMax = 250.0;
  static const qrPreviewMin = 160.0;
  static const qrPreviewMinEmpty = 144.0;
  static const qrPreviewMinLarge = 240.0;

  /// Amostra dentro de Código e Fundo.
  static const optionSwatch = 24.0;

  /// A ação principal: acima da área segura e, no mínimo, da borda.
  static const actionAboveSafeArea = 8.0;
  static const actionMinBottom = 16.0;

  /// Distância do topo seguro até o conteúdo das telas sem cabeçalho.
  static const topContent = 14.0;
}

/// A placa: filete branco, dois parafusos e, no início, os atalhos.
abstract final class AppPlate {
  static const padding = EdgeInsets.fromLTRB(22, 26, 22, 24);

  /// Do filete até a borda.
  static const threadInset = 7.0;
  static const threadStroke = 1.5;
  static const holeDiameter = 9.0;
  static const holeStroke = 1.5;

  /// Respiro da cor da placa em volta do furo.
  static const holeGap = 3.0;

  static const shortcutHeight = 76.0;
  static const shortcutGap = 8.0;

  /// Cabeçalho da ferramenta, abaixo da área segura.
  static const headerHeight = 60.0;
  static const headerLargeHeight = 80.0;

  static const outlineMinHeight = 116.0;
  static const outlinePadding = 18.0;
  static const outlineGap = 12.0;

  /// A placa tracejada dos estados vazios.
  static const emptyWidth = 168.0;
  static const emptyHeight = 104.0;
}

/// A barra de vidro.
abstract final class AppBarGlass {
  static const blurSigma = 14.0;

  /// Saturação de 180%, no formato do `ColorFilter.matrix`.
  static const saturation = <double>[
    1.6296,
    -0.572,
    -0.0576,
    0,
    0,
    -0.1704,
    1.228,
    -0.0576,
    0,
    0,
    -0.1704,
    -0.572,
    1.7424,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
  ];

  static const borderWidth = 1.0;
  static const height = 66.0;
  static const itemHeight = 56.0;
  static const radius = 33.0;
  static const itemRadius = 28.0;
  static const sideMargin = 20.0;

  /// Margem lateral com fonte grande.
  static const narrowSideMargin = 12.0;
  static const padding = 4.0;
  static const icon = 24.0;
  static const iconGap = 3.0;

  /// Distância da base: o maior entre 16 e a área segura menos 8.
  static const minBottom = 16.0;
  static const safeAreaOffset = 8.0;

  /// Distância da base no desenho, com 34 de área segura.
  static const designBottom = 26.0;

  /// Folga no fim da rolagem, para o desenho com [designBottom].
  static const scrollSlack = 116.0;
  static const largeTextScrollSlack = 130.0;
}

abstract final class AppMotion {
  static const progressCycle = Duration(milliseconds: 1000);
  static const progressSteps = 5;

  /// Opacidade de botão, opção e atalho enquanto pressionados.
  static const pressedOpacity = 0.8;

  /// A placa que vira: a volta, o começo do sumiço do início e, depois da
  /// volta, a entrada do conteúdo.
  static const flip = Duration(milliseconds: 360);
  static const flipCurve = Cubic(0.4, 0, 0.1, 1);
  static const flipExit = Duration(milliseconds: 140);
  static const flipContent = Duration(milliseconds: 160);
  static const flipPerspective = 1100.0;

  /// A transparência que troca a virada com "Reduzir Movimento".
  static const flipReduced = Duration(milliseconds: 120);

  static const formCode = Duration(milliseconds: 240);
  static const formCodeSteps = 8;

  static const barMarker = Duration(milliseconds: 220);
  static const barMarkerCurve = Cubic(0.2, 0, 0, 1);

  /// O visto da exportação pronta e quanto ele fica na tela.
  static const doneStroke = Duration(milliseconds: 200);
  static const doneStrokeCurve = Curves.easeOut;
  static const doneHold = Duration(milliseconds: 1500);
}
