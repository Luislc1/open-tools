// tokens.dart e os ícones contra docs/design, a fonte dos valores.
import 'dart:convert';
import 'dart:io';

import 'package:app/core/module/tool_module.dart';
import 'package:app/shared/theme/tokens.dart';
import 'package:app/shared/widgets/line_icon.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final json = jsonDecode(
  File('../docs/design/tokens.json').readAsStringSync(),
) as Map<String, dynamic>;

Color css(String v) {
  if (v.startsWith('#')) {
    return Color(0xFF000000 | int.parse(v.substring(1), radix: 16));
  }
  final p = v
      .substring(v.indexOf('(') + 1, v.length - 1)
      .split(',')
      .map((e) => double.parse(e.trim()))
      .toList();
  return Color.fromARGB(
    (p[3] * 255).round(),
    p[0].toInt(),
    p[1].toInt(),
    p[2].toInt(),
  );
}

const styles = {
  'titulo': AppText.title,
  'marca': AppText.brand,
  'placa': AppText.plate,
  'cabecalho': AppText.header,
  'destaque': AppText.headline,
  'ferramenta': AppText.tool,
  'botao': AppText.button,
  'item': AppText.item,
  'corpo': AppText.body,
  'corpoForte': AppText.bodyStrong,
  'atalho': AppText.shortcut,
  'apoio': AppText.support,
  'barra': AppText.bar,
};

/// Os elementos de um SVG de ícone, na forma comparável.
List<String> svgParts(String svg) => [
  for (final match in RegExp(r'<(path|circle|rect) ([^>]*)/>').allMatches(svg))
    () {
      final a = {
        for (final m in RegExp(r'([\w-]+)="([^"]*)"').allMatches(match[2]!))
          m[1]!: m[2]!,
      };
      double n(String k) => double.parse(a[k]!);
      final filled = a['fill'] == 'currentColor';
      return switch (match[1]) {
        'path' => 'path ${a['d']} $filled',
        'circle' => 'circle ${n('cx')} ${n('cy')} ${n('r')} $filled',
        _ => 'rect ${n('x')} ${n('y')} ${n('width')} ${n('height')} ${n('rx')}',
      };
    }(),
];

List<String> codeParts(ToolIcon icon) => [
  for (final part in icon.parts)
    switch (part) {
      IconPath() => 'path ${part.data} ${part.filled}',
      IconCircle() =>
        'circle ${part.x} ${part.y} ${part.radius} ${part.filled}',
      IconRect() =>
        'rect ${part.x} ${part.y} ${part.width} ${part.height} ${part.radius}',
    },
];

void main() {
  test('o desenho anterior saiu do arquivo', () {
    expect(json.keys, isNot(contains('placaDeBalcao')));
    expect(json.keys, isNot(contains('espacamento')));
    expect(jsonEncode(json), isNot(contains('Schibsted')));
  });

  test('cores', () {
    for (final (name, c) in [
      ('branco', AppColors.light),
      ('preto', AppColors.dark),
    ]) {
      final t = json['temas'][name] as Map<String, dynamic>;
      final cores = t['cores'] as Map<String, dynamic>;
      expect(
        {
          'fundo': c.background,
          'tinta': c.ink,
          'secundaria': c.secondary,
          'linha': c.line,
          'controle': c.control,
          'leve': c.soft,
          'erro': c.error,
          'placa': c.plate,
          'placaPdf': c.pdfPlate,
          'placaScanner': c.scannerPlate,
          'sobrePlaca': c.onPlate,
          'atalho': c.shortcut,
          'sobreAtalho': c.onShortcut,
          'desligado': c.disabled,
        },
        cores.map((k, v) => MapEntry(k, css(v as String))),
        reason: name,
      );
      for (final (g, v) in [
        (c.glass, t['vidro']),
        (c.opaqueBar, t['vidro']['opaca']),
      ]) {
        expect(g.tint, css(v['tinta'] ?? v['fundo']), reason: name);
        expect(g.border, css(v['borda']), reason: name);
        expect(g.selected, css(v['itemAtual']), reason: name);
        expect(g.onSelected, css(v['sobreItemAtual']), reason: name);
        final s = v['sombra'] as List;
        expect(g.shadows.length, s.length);
        for (var i = 0; i < s.length; i++) {
          final b = g.shadows[i];
          expect(
            [b.offset.dx, b.offset.dy, b.blurRadius, b.spreadRadius],
            [s[i]['x'], s[i]['y'], s[i]['desfoque'], s[i]['expansao']],
          );
          expect(b.color, css(s[i]['cor']));
        }
      }
    }
  });

  test('tipografia', () {
    final e = json['tipografia']['estilos'] as Map<String, dynamic>;
    expect(styles.keys, unorderedEquals(e.keys));
    for (final MapEntry(:key, :value) in styles.entries) {
      final t = e[key];
      expect(value.fontFamily, t['familia'], reason: key);
      expect(value.fontSize, t['tamanho'], reason: key);
      expect(value.fontWeight!.value, t['peso'], reason: key);
      expect(value.height, t['alturaLinha'], reason: key);
      expect(
        value.letterSpacing,
        closeTo((t['espacamentoLetras'] as num) * (t['tamanho'] as num), 1e-9),
        reason: key,
      );
    }
  });

  test('raios, bordas, placa, medidas e movimento', () {
    final r = json['raios'], b = json['bordas'], p = json['placa'];
    final m = json['medidas'], bar = m['barra'];
    expect(
      [
        AppRadii.plate,
        AppRadii.thread,
        AppRadii.control,
        AppRadii.swatch,
        AppBarGlass.radius,
        AppBarGlass.itemRadius,
      ],
      [
        r['placa'],
        r['filete'],
        r['controle'],
        r['amostra'],
        r['barra'],
        r['itemBarra'],
      ],
    );
    expect(
      [
        AppSizes.controlBorder,
        AppSizes.currentBorder,
        AppSizes.errorBorder,
        AppSizes.outlineBorder,
        AppSizes.divider,
        AppPlate.threadStroke,
        AppSizes.iconStroke,
      ],
      [
        b['controle'],
        b['controleAtual'],
        b['controleComErro'],
        b['botaoContorno'],
        b['divisoria'],
        b['filete'],
        b['tracoIcone'],
      ],
    );
    expect(
      [
        AppPlate.padding.top,
        AppPlate.padding.left,
        AppPlate.padding.right,
        AppPlate.padding.bottom,
        AppPlate.threadInset,
        AppPlate.holeDiameter,
        AppPlate.holeStroke,
        AppPlate.holeGap,
        AppPlate.shortcutHeight,
        AppPlate.shortcutGap,
        AppSizes.icon,
        AppPlate.headerHeight,
        AppPlate.outlineMinHeight,
        AppPlate.outlinePadding,
        AppPlate.outlineGap,
      ],
      [
        p['margemInterna']['topo'],
        p['margemInterna']['lados'],
        p['margemInterna']['lados'],
        p['margemInterna']['base'],
        p['fileteDaBorda'],
        p['furo']['diametro'],
        p['furo']['traco'],
        p['furo']['folga'],
        p['atalho']['altura'],
        p['atalho']['entre'],
        p['atalho']['icone'],
        60,
        p['deContorno']['alturaMinima'],
        p['deContorno']['margemInterna'],
        p['deContorno']['entre'],
      ],
    );
    expect(
      [
        AppSizes.minTouch,
        AppSizes.screenMargin,
        AppSizes.fieldHeight,
        AppSizes.choiceHeight,
        AppSizes.iconChoiceHeight,
        AppSizes.choiceGap,
        AppSizes.fieldGap,
        AppSizes.buttonHeight,
        AppSizes.listRowHeight,
        AppSizes.comingSoonHeight,
        AppSizes.channelRow,
        AppSizes.channelTrack,
        AppSizes.channelThumb,
        AppSizes.colorSwatch,
        AppSizes.qrPreviewMax,
        AppSizes.qrPreviewMin,
        AppSizes.qrPreviewMinEmpty,
        AppSizes.actionAboveSafeArea,
        AppSizes.actionMinBottom,
        AppSizes.largeIcon,
      ],
      [
        m['toqueMinimo'],
        m['margemTela'],
        m['campo'],
        m['opcao'],
        m['tipo'],
        m['entreOpcoes'],
        m['entreCampos'],
        m['botao'],
        m['linhaPerfil'],
        m['itemEmBreve'],
        m['canalRgb'],
        m['trilhoCanal'],
        m['cursorCanal'],
        m['amostraNoHex'],
        m['qr']['previaMaxima'],
        m['qr']['previaMinimaNaCriacao'],
        m['qr']['previaMinimaVazia'],
        m['acaoAcimaDaBase'],
        m['acaoMinimoDaBorda'],
        json['fonteAmpliada']['iconeGrande'],
      ],
    );
    expect(
      [
        AppBarGlass.height,
        AppBarGlass.itemHeight,
        AppBarGlass.sideMargin,
        AppBarGlass.narrowSideMargin,
        AppBarGlass.padding,
        AppBarGlass.icon,
        AppBarGlass.iconGap,
        AppBarGlass.scrollSlack,
        AppBarGlass.largeTextScrollSlack,
      ],
      [
        bar['altura'],
        bar['altoItem'],
        bar['margemLateral'],
        bar['margemLateralFonteGrande'],
        bar['margemInterna'],
        bar['icone'],
        bar['entreIconeERotulo'],
        m['fimDaRolagemComBarra'],
        m['fimDaRolagemComBarraFonteGrande'],
      ],
    );
    final motion = json['movimento'];
    List<double> curve(Cubic c) => [c.a, c.b, c.c, c.d];
    final flip = motion['virarPlaca'];
    expect(AppMotion.flip.inMilliseconds, flip['duracao']);
    expect(curve(AppMotion.flipCurve), flip['curva']);
    expect(AppMotion.flipExit.inMilliseconds, flip['saidaDoInicio']);
    expect(AppMotion.flipContent.inMilliseconds, flip['entradaDoConteudo']);
    expect(AppMotion.flipPerspective, flip['perspectiva']);
    expect(
      flip['reduzido'],
      contains('${AppMotion.flipReduced.inMilliseconds}'),
    );
    final form = motion['formarCodigo'];
    expect(AppMotion.formCode.inMilliseconds, form['duracao']);
    expect(AppMotion.formCodeSteps, form['passos']);
    final marker = motion['marcaDaBarra'];
    expect(AppMotion.barMarker.inMilliseconds, marker['duracao']);
    expect(curve(AppMotion.barMarkerCurve), marker['curva']);
    final done = motion['exportacaoPronta'];
    expect(AppMotion.doneStroke.inMilliseconds, done['tracoDoVisto']);
    expect(AppMotion.doneStrokeCurve, Curves.easeOut);
    expect(done['curva'], 'easeOut');
    expect(AppMotion.doneHold.inMilliseconds, done['permanencia']);
    expect(AppMotion.pressedOpacity, motion['toque']['opacidade']);
    expect(AppMotion.progressSteps, motion['progresso']['passos']);
    expect(
      AppMotion.progressCycle.inMilliseconds,
      motion['progresso']['ciclo'],
    );
    expect(AppTextScale.max, json['fonteAmpliada']['escalaMaxima']);
    expect(AppTextScale.large, json['fonteAmpliada']['grande']);
  });

  test('vidro', () {
    expect(AppBarGlass.saturation, [
      for (final row in json['vidro']['matrizSaturacao'] as List) ...[
        ...row as List,
        0,
        0,
      ],
      0,
      0,
      0,
      1,
      0,
    ]);
    expect(AppBarGlass.blurSigma, json['vidro']['desfoqueSigma']);
  });

  for (final (file, icon) in [
    ('abrir', LineIcons.forward),
    ('alerta', LineIcons.alert),
    ('audio-e-video', LineIcons.media),
    ('calculadoras', LineIcons.calculator),
    ('certo', LineIcons.ok),
    ('contato', LineIcons.contact),
    ('converter', LineIcons.converter),
    ('digitalizar', LineIcons.scanner),
    ('historico', LineIcons.history),
    ('imagens', LineIcons.image),
    ('informacao', LineIcons.info),
    ('link', LineIcons.link),
    ('mais', LineIcons.plus),
    ('menu', LineIcons.menu),
    ('pdf', LineIcons.pdf),
    ('perfil', LineIcons.profile),
    ('qr-code', LineIcons.qrCode),
    ('texto', LineIcons.text),
    ('textos', LineIcons.texts),
    ('visto', LineIcons.check),
    ('voltar', LineIcons.back),
    ('wifi', LineIcons.wifi),
  ]) {
    test('o ícone $file é o do desenho e pode ser desenhado', () {
      final svg = File('../docs/design/icones/$file.svg').readAsStringSync();

      expect(codeParts(icon), svgParts(svg));
      for (final part in icon.parts.whereType<IconPath>()) {
        final bounds = iconPathFrom(part.data).getBounds();
        expect(bounds.left, greaterThanOrEqualTo(0));
        expect(bounds.top, greaterThanOrEqualTo(0));
        expect(bounds.right, lessThanOrEqualTo(ToolIcon.size));
        expect(bounds.bottom, lessThanOrEqualTo(ToolIcon.size));
      }
    });
  }
}
