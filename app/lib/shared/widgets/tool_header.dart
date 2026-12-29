import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'line_icon.dart';
import 'plate.dart';
import 'scaled_text.dart';

/// Cabeçalho: Voltar e o título. Dentro de uma ferramenta é a placa, presa no
/// alto; [ToolHeader.neutral] serve às telas que não são de ferramenta. Ocupa a
/// área segura de cima, então vai direto no topo da tela.
class ToolHeader extends StatelessWidget {
  const ToolHeader({super.key, required this.title, this.onBack})
    : _plate = true;

  /// Para Meu contato e Privacidade.
  const ToolHeader.neutral({super.key, required this.title, this.onBack})
    : _plate = false;

  final String title;

  /// Sem valor, fecha a tela atual.
  final VoidCallback? onBack;
  final bool _plate;

  static const _bottom = 8.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final safe = MediaQuery.paddingOf(context);
    final large = AppTextScale.of(context) >= AppTextScale.singleColumn;
    final height = large ? AppPlate.headerLargeHeight : AppPlate.headerHeight;
    final color = _plate ? colors.onPlate : colors.ink;
    final content = Container(
      constraints: BoxConstraints(minHeight: safe.top + height),
      padding: EdgeInsets.fromLTRB(
        safe.left + (_plate ? 14 : 6),
        safe.top,
        safe.right + AppSizes.screenMargin,
        _bottom,
      ),
      alignment: Alignment.centerLeft,
      child: Row(
        spacing: 6,
        children: [
          MergeSemantics(
            child: Semantics(
              button: true,
              label: MaterialLocalizations.of(context).backButtonTooltip,
              child: InkWell(
                onTap: onBack ?? () => Navigator.of(context).maybePop(),
                child: SizedBox.square(
                  dimension: AppSizes.minTouch,
                  child: Center(child: LineIcon(LineIcons.back, color: color)),
                ),
              ),
            ),
          ),
          Expanded(
            child: Semantics(
              header: true,
              child: ScaledText(
                title,
                style: AppText.header.copyWith(color: color),
                maxScale: AppTextScale.large,
              ),
            ),
          ),
        ],
      ),
    );
    // O InkWell precisa de um Material por cima da pintura da placa.
    final header = Material(type: MaterialType.transparency, child: content);
    if (!_plate) return header;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Sobre a placa, a barra de status é branca nos dois temas.
      value: SystemUiOverlayStyle.light,
      child: CustomPaint(
        painter: PlatePainter(
          color: colors.plate,
          thread: colors.onPlate,
          header: true,
          holeCenter: safe.top + (height - _bottom) / 2,
        ),
        child: header,
      ),
    );
  }
}
