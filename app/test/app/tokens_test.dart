// tokens.dart contra docs/design/tokens.json, a fonte dos valores.
import 'dart:convert';
import 'dart:io';

import 'package:app/shared/theme/tokens.dart';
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
  'destaque': AppText.headline,
  'ferramenta': AppText.tool,
  'botao': AppText.button,
  'corpo': AppText.body,
  'corpoForte': AppText.bodyStrong,
  'cabecalho': AppText.header,
  'apoio': AppText.support,
  'legenda': AppText.caption,
  'barra': AppText.bar,
  'barraAtual': AppText.barSelected,
};

void main() {
  test('cores', () {
    for (final (name, c) in [
      ('branco', AppColors.light),
      ('preto', AppColors.dark),
    ]) {
      final t = json['temas'][name] as Map<String, dynamic>;
      final cores = t['cores'];
      expect(c.background, css(cores['fundo']));
      expect(c.ink, css(cores['tinta']));
      expect(c.secondary, css(cores['secundaria']));
      expect(c.line, css(cores['linha']));
      expect(c.control, css(cores['controle']));
      expect(c.error, css(cores['erro']));
      for (final (g, v) in [
        (c.glass, t['vidro']),
        (c.opaqueBar, t['vidro']['opaca']),
      ]) {
        expect(g.tint, css(v['tinta'] ?? v['fundo']), reason: name);
        expect(g.border, css(v['borda']), reason: name);
        expect(g.selected, css(v['itemAtual']), reason: name);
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
    for (final MapEntry(:key, :value) in styles.entries) {
      final t = e[key];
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

  test('vidro, ícones e medidas', () {
    final m = json['medidas'];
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
    expect(
      [
        AppBarGlass.height,
        AppBarGlass.itemHeight,
        AppBarGlass.sideMargin,
        AppBarGlass.padding,
        AppBarGlass.icon,
        AppBarGlass.iconGap,
      ],
      [
        m['barra']['altura'],
        m['barra']['altoItem'],
        m['barra']['margemLateral'],
        m['barra']['margemInterna'],
        m['barra']['icone'],
        m['barra']['entreIconeERotulo'],
      ],
    );
    expect(
      [
        AppSizes.minTouch,
        AppSizes.toolHeaderHeight,
        AppSizes.menuHeaderHeight,
        AppSizes.menuItemHeight,
        AppSizes.menuIcon,
        AppSizes.fieldHeight,
        AppSizes.fieldLabelWidth,
        AppSizes.shortFieldLabelWidth,
        AppSizes.buttonHeight,
        AppSizes.tabHeight,
        AppSizes.listRowHeight,
      ],
      [
        m['toqueMinimo'],
        m['cabecalhoFerramenta'],
        m['cabecalhoMenu'],
        m['itemMenu'],
        m['iconeMenu'],
        m['campo'],
        m['larguraRotuloCampo'],
        m['larguraRotuloEndereco'],
        m['botao'],
        m['aba'],
        m['linhaPerfil'],
      ],
    );
    final icons = json['icones'];
    for (final (k, v) in [
      ('simbolo', AppGrids.symbol),
      ('qr-code', AppGrids.qrCode),
      ('pdf', AppGrids.pdf),
      ('digitalizar', AppGrids.scanner),
      ('imagens', AppGrids.image),
      ('converter-arquivos', AppGrids.converter),
      ('audio-e-video', AppGrids.media),
      ('textos', AppGrids.text),
      ('calculadoras', AppGrids.calculator),
    ]) {
      expect(v, icons[k], reason: k);
    }
  });
}
