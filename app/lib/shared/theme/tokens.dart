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
    required this.error,
    required this.glass,
    required this.opaqueBar,
  });

  static const light = AppColors(
    background: Color(0xFFFFFFFF),
    ink: Color(0xFF000000),
    secondary: Color(0xFF595959),
    line: Color(0xFFD6D6D6),
    control: Color(0xFF858585),
    error: Color(0xFFC4001A),
    glass: GlassColors(
      tint: Color(0x9EFFFFFF),
      border: Color(0xE6FFFFFF),
      selected: Color(0x1A000000),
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
      border: Color(0xFF000000),
      selected: Color(0xFFE6E6E6),
      shadows: [],
    ),
  );

  static const dark = AppColors(
    background: Color(0xFF000000),
    ink: Color(0xFFFFFFFF),
    secondary: Color(0xFFA6A6A6),
    line: Color(0xFF333333),
    control: Color(0xFF7D7D7D),
    error: Color(0xFFFF7A7A),
    glass: GlassColors(
      tint: Color(0xC21E1E1E),
      border: Color(0x47FFFFFF),
      selected: Color(0x2BFFFFFF),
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
      selected: Color(0xFF2B2B2B),
      shadows: [],
    ),
  );

  /// Fundo da tela.
  final Color background;

  /// Texto, ícone e botão.
  final Color ink;

  /// Rótulo, apoio e "Em breve".
  final Color secondary;

  /// Só separa conteúdo.
  final Color line;

  /// Borda de campo e de botão.
  final Color control;

  final Color error;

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
    required this.shadows,
  });

  final Color tint;
  final Color border;

  /// Fundo do item atual.
  final Color selected;
  final List<BoxShadow> shadows;
}

extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}

/// Estilos sem cor. O comentário de cada um em tokens.json diz o uso.
abstract final class AppText {
  static const family = 'Schibsted Grotesk';

  static const title = TextStyle(
    fontFamily: family,
    fontSize: 40,
    fontWeight: FontWeight.w800,
    height: 1.1,
    letterSpacing: -1.2,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static const brand = TextStyle(
    fontFamily: family,
    fontSize: 32,
    fontWeight: FontWeight.w800,
    height: 1.3,
    letterSpacing: -0.96,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static const headline = TextStyle(
    fontFamily: family,
    fontSize: 26,
    fontWeight: FontWeight.w800,
    height: 1.1,
    letterSpacing: -0.52,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static const tool = TextStyle(
    fontFamily: family,
    fontSize: 20,
    fontWeight: FontWeight.w800,
    height: 1.15,
    letterSpacing: -0.2,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static const button = TextStyle(
    fontFamily: family,
    fontSize: 18,
    fontWeight: FontWeight.w800,
    height: 1.3,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static const body = TextStyle(
    fontFamily: family,
    fontSize: 17,
    fontWeight: FontWeight.w400,
    height: 1.3,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static const bodyStrong = TextStyle(
    fontFamily: family,
    fontSize: 17,
    fontWeight: FontWeight.w700,
    height: 1.3,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// O valor HEX na tela de aparência.
  static const hex = TextStyle(
    fontFamily: family,
    fontSize: 30,
    fontWeight: FontWeight.w800,
    height: 1.3,
    letterSpacing: -0.3,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static const header = TextStyle(
    fontFamily: family,
    fontSize: 17,
    fontWeight: FontWeight.w800,
    height: 1.3,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static const support = TextStyle(
    fontFamily: family,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.3,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static const caption = TextStyle(
    fontFamily: family,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.25,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static const bar = TextStyle(
    fontFamily: family,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.2,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static const barSelected = TextStyle(
    fontFamily: family,
    fontSize: 12,
    fontWeight: FontWeight.w800,
    height: 1.2,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );
}

/// Até onde cada texto amplia.
abstract final class AppTextScale {
  /// Teto do app inteiro.
  static const max = 2.0;

  /// Textos de 26 ou mais.
  static const large = 1.5;

  /// A partir daqui o rótulo vai para cima do valor.
  static const stackedLabel = 1.2;

  /// A partir daqui o que estava lado a lado fica em uma coluna.
  static const singleColumn = 1.5;

  /// Quanto o texto está ampliado, medido no corpo do texto.
  static double of(BuildContext context) {
    final size = AppText.body.fontSize!;
    return MediaQuery.textScalerOf(context).scale(size) / size;
  }
}

abstract final class AppSizes {
  static const screenMargin = 20.0;
  static const minTouch = 44.0;

  static const divider = 1.0;
  static const controlBorder = 1.0;
  static const errorBorder = 3.0;
  static const selectedTabBorder = 4.0;
  static const iconStroke = 2.4;

  static const toolHeaderHeight = 44.0;
  static const menuHeaderHeight = 84.0;
  static const menuItemHeight = 202.0;

  /// Item do menu em uma coluna.
  static const menuRowHeight = 106.0;
  static const menuIcon = 66.0;

  /// Entre o ícone e o nome, no item de uma coluna.
  static const menuIconGap = 20.0;
  static const brandSymbol = 35.0;

  /// Largura de "Calculadoras" em 20, usada para decidir o menu em uma coluna.
  static const longestToolName = 132.0;

  /// Abaixo disto a tela é tratada como estreita.
  static const narrowScreen = 360.0;

  static const fieldHeight = 58.0;
  static const fieldLabelWidth = 112.0;
  static const shortFieldLabelWidth = 92.0;
  static const buttonHeight = 58.0;
  static const tabHeight = 48.0;
  static const listRowHeight = 54.0;
  static const emptyIllustration = 132.0;

  /// Lado do código na tela de criação.
  static const qrCreate = 262.0;

  /// Amostra de cor ao lado da prévia.
  static const colorSwatch = 48.0;

  /// Amostra da cor em edição, na tela de aparência.
  static const colorSwatchLarge = 60.0;

  /// Lado do código na tela de aparência.
  static const qrAppearance = 236.0;

  /// Linha de um canal RGB, o cursor e o trilho.
  static const channelRow = 48.0;
  static const channelThumb = 22.0;
  static const channelTrack = 2.0;

  /// Distância do topo seguro até o conteúdo.
  static const topMenuAndTools = 9.0;
  static const topTabTitle = 17.0;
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
  static const sideMargin = 32.0;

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
}

/// Ícones em grade: '#' é pinta, '.' é vazio.
abstract final class AppGrids {
  static const symbol = [
    '#######',
    '#.....#',
    '#.###..',
    '#.###..',
    '#.###..',
    '#.....#',
    '#######',
  ];

  static const qrCode = [
    '#####.#####',
    '#...#.#...#',
    '#.#.#.#.#.#',
    '#...#.#...#',
    '#####.#####',
    '...........',
    '#####.##.##',
    '#...#.#..#.',
    '#.#.#..##.#',
    '#...#.#.#..',
    '#####.##.##',
  ];

  static const pdf = [
    '.#######...',
    '.#.....##..',
    '.#.....###.',
    '.#.......#.',
    '.#.#####.#.',
    '.#.......#.',
    '.#.#####.#.',
    '.#.......#.',
    '.#.###...#.',
    '.#.......#.',
    '.#########.',
  ];

  static const scanner = [
    '###.....###',
    '#.........#',
    '#..#####..#',
    '...#...#...',
    '...#...#...',
    '###########',
    '...#...#...',
    '...#...#...',
    '#..#####..#',
    '#.........#',
    '###.....###',
  ];

  static const image = [
    '###########',
    '#.........#',
    '#......##.#',
    '#......##.#',
    '#.........#',
    '#...#.....#',
    '#..###..#.#',
    '#.#########',
    '###########',
    '###########',
    '###########',
  ];

  static const converter = [
    '......#....',
    '......##...',
    '##########.',
    '##########.',
    '......##...',
    '......#....',
    '....#......',
    '...##......',
    '.##########',
    '.##########',
    '...##......',
  ];

  static const media = [
    '###########',
    '#.........#',
    '#..#......#',
    '#..###....#',
    '#..#####..#',
    '#..######.#',
    '#..#####..#',
    '#..###....#',
    '#..#......#',
    '#.........#',
    '###########',
  ];

  static const text = [
    '###########',
    '###########',
    '##..###..##',
    '#...###...#',
    '....###....',
    '....###....',
    '....###....',
    '....###....',
    '....###....',
    '...#####...',
    '...#####...',
  ];

  static const calculator = [
    '###########',
    '#.........#',
    '#.#######.#',
    '#.#######.#',
    '#.........#',
    '#.##.##.#.#',
    '#.##.##.#.#',
    '#.........#',
    '#.##.##.#.#',
    '#.##.##.#.#',
    '###########',
  ];
}
