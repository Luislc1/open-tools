import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'line_icon.dart';

/// Cabeçalho das telas de ferramenta: Voltar à esquerda e o título no centro.
/// Cuida da área segura do topo.
class ToolHeader extends StatelessWidget {
  const ToolHeader({super.key, required this.title, this.onBack});

  final String title;

  /// Sem valor, fecha a tela atual.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final back = MaterialLocalizations.of(context).backButtonTooltip;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSizes.screenMargin,
          AppSizes.topMenuAndTools,
          AppSizes.screenMargin,
          0,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSizes.toolHeaderHeight,
          ),
          child: Row(
            children: [
              MergeSemantics(
                child: Semantics(
                  button: true,
                  label: back,
                  child: InkWell(
                    onTap: onBack ?? () => Navigator.maybePop(context),
                    child: const SizedBox.square(
                      dimension: AppSizes.minTouch,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: LineIcon(LineIcons.back),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: AppText.header,
                  ),
                ),
              ),
              // Equilibra o botão, para o título ficar no centro da tela.
              const SizedBox(width: AppSizes.minTouch),
            ],
          ),
        ),
      ),
    );
  }
}
