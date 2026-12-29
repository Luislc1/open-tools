import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/module/tool_module.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/line_icon.dart';
import '../../domain/history_entry.dart';
import '../../domain/qr_matrix.dart';
import '../preview/qr_preview.dart';

const _seal = 44.0;
const _gap = 14.0;

/// Um item da lista: o tipo, o nome e, menos no Wi-Fi, o código.
class HistoryItem extends StatelessWidget {
  const HistoryItem({
    super.key,
    required this.entry,
    required this.matrix,
    required this.onTap,
    required this.deleteLabel,
    required this.onDelete,
    required this.divider,
  });

  final HistoryEntry entry;

  /// A miniatura, se houver.
  final QrMatrix? matrix;
  final VoidCallback onTap;

  /// A ação de apagar para o leitor de tela.
  final String deleteLabel;
  final VoidCallback onDelete;

  /// Se há um item acima, no mesmo grupo.
  final bool divider;

  // Ponto de quebra antes de ponto e barra, para um endereço não partir no meio
  // de uma palavra.
  static final _breakable = RegExp('(?=[./])');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final content = entry.content;
    final (ToolIcon icon, String kind) = switch (content) {
      HistoryLink() => (LineIcons.link, l10n.historyTypeLink),
      HistoryText() => (LineIcons.text, l10n.historyTypeText),
      HistoryContact() => (LineIcons.contact, l10n.historyTypeContact),
      HistoryWifi(needsPassword: true) => (
        LineIcons.wifi,
        l10n.historyTypeWifi,
      ),
      HistoryWifi() => (LineIcons.wifi, l10n.historyTypeWifiOpen),
    };
    final title = content is HistoryLink
        ? content.title.split(_breakable).join('\u200B')
        : content.title;
    final matrix = this.matrix;
    return MergeSemantics(
      child: Semantics(
        button: true,
        customSemanticsActions: {
          CustomSemanticsAction(label: deleteLabel): onDelete,
        },
        child: Material(
          color: colors.background,
          child: InkWell(
            onTap: onTap,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (divider)
                  Padding(
                    padding: const EdgeInsets.only(left: _seal + _gap),
                    child: Container(
                      height: AppSizes.divider,
                      color: colors.line,
                    ),
                  ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 68),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      spacing: _gap,
                      children: [
                        Container(
                          width: _seal,
                          height: _seal,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: colors.ink,
                              width: AppSizes.outlineBorder,
                            ),
                            borderRadius: BorderRadius.circular(
                              AppRadii.control,
                            ),
                          ),
                          child: LineIcon(icon, color: colors.ink),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                semanticsLabel: content.title,
                                style: AppText.item.copyWith(color: colors.ink),
                              ),
                              Text(
                                kind,
                                style: AppText.support.copyWith(
                                  color: colors.secondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (matrix != null)
                          ExcludeSemantics(
                            child: CustomPaint(
                              size: const Size.square(_seal),
                              painter: QrPainter(matrix, entry.style),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
