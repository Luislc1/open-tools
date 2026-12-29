import 'package:material_ui/material_ui.dart';

import '../../../../shared/theme/tokens.dart';

/// A prévia com as ações de aparência: lado a lado, ou uma sobre a outra com a
/// fonte grande.
class PreviewSection extends StatelessWidget {
  const PreviewSection({
    super.key,
    required this.preview,
    required this.actions,
    required this.stacked,
  });

  final Widget preview;
  final Widget actions;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    // A altura também é limitada para o cálculo da altura intrínseca.
    final code = ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: AppSizes.qrPreviewMax,
        maxHeight: AppSizes.qrPreviewMax,
      ),
      child: preview,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.screenMargin,
        16,
        AppSizes.screenMargin,
        12,
      ),
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                Center(child: code),
                actions,
              ],
            )
          // As ações ocupam a altura da prévia, ou a própria, se for maior.
          : IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                spacing: 16,
                children: [
                  Flexible(
                    child: Align(
                      alignment: Alignment.topLeft,
                      heightFactor: 1,
                      child: code,
                    ),
                  ),
                  actions,
                ],
              ),
            ),
    );
  }
}
