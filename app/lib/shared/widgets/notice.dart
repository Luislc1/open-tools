import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/module/tool_module.dart';
import '../theme/tokens.dart';
import 'line_icon.dart';

/// Frase sob o conteúdo: confirmação, erro (com ícone, além da cor) ou
/// orientação.
class Notice extends StatelessWidget {
  const Notice.good(
    this.message, {
    super.key,
    this.tight = false,
    this.live,
    this.centered = false,
  }) : _kind = _Kind.good,
       info = false,
       title = false;
  const Notice.error(
    this.message, {
    super.key,
    this.tight = false,
    this.live,
    this.centered = false,
  }) : _kind = _Kind.error,
       info = false,
       title = false;
  const Notice.neutral(
    this.message, {
    super.key,
    this.tight = false,
    this.live,
    this.centered = false,
    this.info = false,
  }) : _kind = _Kind.neutral,
       title = false;

  /// Erro que abre um bloco, em destaque e sem a margem em volta.
  const Notice.errorTitle(this.message, {super.key, this.live})
    : _kind = _Kind.error,
      tight = false,
      centered = false,
      info = false,
      title = true;

  /// O lugar de um aviso centralizado que ainda vai chegar, para nada mudar
  /// de tamanho quando ele aparecer.
  static Widget space() => const _NoticeSpace();

  final String message;
  final _Kind _kind;

  /// Mais perto do conteúdo.
  final bool tight;
  final bool title;

  /// Sob a prévia: no meio, sem margem em cima. Com fonte grande, à esquerda.
  final bool centered;

  /// O ícone de informação, nos avisos neutros sobre um valor.
  final bool info;

  /// Se o leitor de tela anuncia a frase quando ela aparece ou muda. Sem valor,
  /// só os erros. Quem anuncia por conta própria passa `false`.
  final bool? live;

  static const _iconSize = 20.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = switch (_kind) {
      _Kind.good => colors.ink,
      _Kind.error => colors.error,
      _Kind.neutral => colors.secondary,
    };
    final style =
        (title
                ? AppText.bodyStrong
                : AppText.support.copyWith(
                    fontWeight: _kind == _Kind.error ? FontWeight.w600 : null,
                  ))
            .copyWith(color: color);
    final size = _iconSize * min(AppTextScale.of(context), AppTextScale.large);
    // O ícone fica no meio da primeira linha, em qualquer tamanho de fonte.
    final line =
        MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height!;
    final ToolIcon? icon = switch (_kind) {
      _Kind.good => LineIcons.ok,
      _Kind.error => LineIcons.alert,
      _Kind.neutral => info ? LineIcons.info : null,
    };
    final middle = centered && AppTextScale.of(context) < AppTextScale.large;
    final text = Text(
      message,
      style: style,
      textAlign: middle ? TextAlign.center : null,
    );
    return Semantics(
      container: true,
      liveRegion: live ?? _kind == _Kind.error,
      child: Padding(
        padding: title
            ? EdgeInsets.zero
            : EdgeInsets.fromLTRB(
                AppSizes.screenMargin,
                centered
                    ? 0
                    : tight
                    ? 8
                    : 12,
                AppSizes.screenMargin,
                centered ? 12 : 0,
              ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: middle
              ? MainAxisAlignment.center
              : MainAxisAlignment.start,
          children: [
            if (icon != null) ...[
              Padding(
                padding: EdgeInsets.only(top: max(0, (line - size) / 2)),
                // No erro o círculo é cheio, com a marca na cor do fundo.
                child: LineIcon(
                  icon,
                  color: color,
                  size: size,
                  fill: _kind == _Kind.error ? colors.background : null,
                ),
              ),
              const SizedBox(width: 8),
            ],
            middle ? Flexible(child: text) : Expanded(child: text),
          ],
        ),
      ),
    );
  }
}

enum _Kind { good, error, neutral }

class _NoticeSpace extends StatelessWidget {
  const _NoticeSpace();

  @override
  Widget build(BuildContext context) {
    final line =
        MediaQuery.textScalerOf(context).scale(AppText.support.fontSize!) *
        AppText.support.height!;
    final icon =
        Notice._iconSize * min(AppTextScale.of(context), AppTextScale.large);
    return SizedBox(height: max(line, icon) + AppSizes.fieldGap);
  }
}
