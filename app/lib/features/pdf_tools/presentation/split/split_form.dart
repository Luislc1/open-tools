import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/choice_group.dart';
import '../../../../shared/widgets/labeled_field.dart';
import '../../../../shared/widgets/line_icon.dart';
import '../../../../shared/widgets/notice.dart';
import '../../domain/pdf_writer.dart';
import 'split_messages.dart';
import 'split_state.dart';
import 'split_view_model.dart';

const _side = EdgeInsets.symmetric(horizontal: AppSizes.screenMargin);

/// O arquivo escolhido: miniatura, nome, páginas e tamanho, Trocar.
class SplitFileCard extends StatelessWidget {
  const SplitFileCard({
    super.key,
    required this.name,
    this.source,
    this.thumbnail,
    this.onChange,
  });

  final String name;

  /// Sem valor, o arquivo ainda está sendo lido.
  final PdfSource? source;
  final Uint8List? thumbnail;

  /// Sem valor, a ação de trocar some.
  final VoidCallback? onChange;

  static const _thumbnail = Size(40, 52);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final large = AppTextScale.of(context) >= AppTextScale.singleColumn;
    final source = this.source;
    final details = source == null
        ? l10n.pdfSplitReadingFile
        : l10n.pdfSplitDetails(source.pageCount, megabytes(source.sizeInBytes));
    final tags = [
      if (source != null) ...[
        if (source.features.contains(PdfFeature.signature)) l10n.pdfSplitSigned,
        if (source.features.contains(PdfFeature.form)) l10n.pdfSplitForm,
      ],
    ];
    final text = Semantics(
      container: true,
      label: [isolated(name), details, ...tags].join(', '),
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: AppText.item.copyWith(color: colors.ink)),
            Text(
              details,
              style: AppText.support.copyWith(color: colors.secondary),
            ),
            for (final tag in tags) _Tag(tag),
          ],
        ),
      ),
    );
    final change = onChange == null
        ? null
        : Semantics(
            button: true,
            label: l10n.pdfSplitChangeLabel,
            excludeSemantics: true,
            onTap: onChange,
            child: TextButton(
              onPressed: onChange,
              style: TextButton.styleFrom(
                foregroundColor: colors.ink,
                minimumSize: const Size.square(AppSizes.minTouch),
                padding: EdgeInsets.zero,
                textStyle: AppText.bodyStrong.copyWith(
                  decoration: TextDecoration.underline,
                ),
              ),
              child: Text(l10n.pdfSplitChange),
            ),
          );
    return Container(
      margin: _side,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: colors.line, width: AppSizes.divider),
        ),
      ),
      // Com fonte grande, a largura é do nome, e Trocar desce.
      child: large
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [text, ?change],
            )
          : Row(
              spacing: 12,
              children: [
                ExcludeSemantics(child: _preview(colors)),
                Expanded(child: text),
                ?change,
              ],
            ),
    );
  }

  Widget _preview(AppColors colors) {
    final fallback = Center(
      child: LineIcon(LineIcons.pdf, color: colors.onShortcut),
    );
    final bytes = thumbnail;
    return Container(
      width: _thumbnail.width,
      height: _thumbnail.height,
      // A página continua branca no tema preto, porque é o documento.
      color: colors.shortcut,
      foregroundDecoration: BoxDecoration(
        border: Border.all(color: colors.control),
      ),
      child: bytes == null
          ? fallback
          : Image.memory(
              bytes,
              fit: BoxFit.contain,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => fallback,
            ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.swatch),
        border: Border.all(color: colors.control),
      ),
      child: Text(label, style: AppText.support.copyWith(color: colors.ink)),
    );
  }
}

/// Como dividir e, por intervalos, o campo.
class SplitForm extends StatefulWidget {
  const SplitForm({
    super.key,
    required this.mode,
    required this.ranges,
    required this.pageCount,
    required this.onMode,
    required this.onRanges,
    required this.onLeave,
    this.error,
  });

  final SplitMode mode;
  final String ranges;
  final int pageCount;
  final String? error;
  final ValueChanged<SplitMode> onMode;
  final ValueChanged<String> onRanges;

  /// A pessoa saiu do campo.
  final VoidCallback onLeave;

  @override
  State<SplitForm> createState() => _SplitFormState();
}

class _SplitFormState extends State<SplitForm> {
  late final _controller = TextEditingController(text: widget.ranges);
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_leave);
  }

  void _leave() {
    if (!_focus.hasFocus) widget.onLeave();
  }

  @override
  void didUpdateWidget(SplitForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Um arquivo novo limpa o campo.
    if (_controller.text != widget.ranges) _controller.text = widget.ranges;
  }

  @override
  void dispose() {
    _focus
      ..removeListener(_leave)
      ..dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final support = AppText.support.copyWith(color: colors.secondary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: _side.copyWith(top: 12, bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 6,
            children: [
              Semantics(
                header: true,
                child: Text(l10n.pdfSplitMode, style: support),
              ),
              ChoiceGroup(
                labels: [l10n.pdfSplitByRanges, l10n.pdfSplitEveryPage],
                selected: widget.mode.index,
                onSelected: (index) => widget.onMode(SplitMode.values[index]),
              ),
            ],
          ),
        ),
        if (widget.mode == SplitMode.ranges)
          LabeledField(
            label: l10n.pdfSplitRangesLabel,
            hint: l10n.pdfSplitRangesHint,
            controller: _controller,
            focusNode: _focus,
            autocorrect: false,
            // No iOS, abre os números com hífen e vírgula.
            keyboardType: const TextInputType.numberWithOptions(signed: true),
            textInputAction: TextInputAction.done,
            onChanged: widget.onRanges,
            errorText: widget.error,
            notes: [
              Padding(
                padding: _side.copyWith(top: 6),
                child: Text(
                  l10n.pdfSplitRangesHelp(widget.pageCount),
                  style: support,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// Quantos arquivos vão sair e os primeiros nomes.
class SplitPreview extends StatelessWidget {
  const SplitPreview({
    super.key,
    required this.mode,
    required this.parts,
    required this.names,
  });

  final SplitMode mode;
  final List<PageRange> parts;
  final List<String> names;

  /// Quantos arquivos aparecem pelo nome.
  static const shown = 4;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final support = AppText.support.copyWith(color: colors.secondary);
    final count = parts.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: _side.copyWith(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: [
              Text(
                previewTitle(l10n, mode, count),
                style: AppText.bodyStrong.copyWith(color: colors.ink),
              ),
              for (var i = 0; i < count && i < shown; i++)
                MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        names[i],
                        style: AppText.support.copyWith(color: colors.ink),
                      ),
                      Text(pagesLabel(l10n, parts[i]), style: support),
                    ],
                  ),
                ),
              if (count > shown)
                Text(l10n.pdfSplitMore(count - shown), style: support),
            ],
          ),
        ),
        if (count > SplitViewModel.manyParts)
          Notice.neutral(l10n.pdfSplitMany(count), info: true),
      ],
    );
  }
}

/// A faixa "Antes de dividir": só o que este arquivo pode perder.
class SplitLosses extends StatelessWidget {
  const SplitLosses({super.key, required this.name, required this.losses});

  final String name;
  final Set<PdfFeature> losses;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final lines = [
      if (losses.contains(PdfFeature.signature))
        l10n.pdfSplitLossSignature(isolated(name)),
      if (losses.contains(PdfFeature.form))
        l10n.pdfSplitLossForm(isolated(name)),
      if (losses.contains(PdfFeature.links)) l10n.pdfSplitLossLinks,
      if (losses.contains(PdfFeature.bookmarks)) l10n.pdfSplitLossBookmarks,
    ];
    final style = AppText.support.copyWith(color: colors.ink);
    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSizes.screenMargin,
        14,
        AppSizes.screenMargin,
        0,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: colors.soft,
        borderRadius: BorderRadius.circular(AppRadii.control),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.pdfSplitBefore,
              style: AppText.bodyStrong.copyWith(color: colors.ink),
            ),
          ),
          for (final line in lines) Text(line, style: style),
        ],
      ),
    );
  }
}

/// O arquivo que não entrou, e o motivo.
class SplitRefused extends StatelessWidget {
  const SplitRefused({
    super.key,
    required this.refusal,
    required this.kept,
    required this.onDismiss,
  });

  final SplitRefusal refusal;

  /// Se o arquivo anterior continua na tela.
  final bool kept;
  final VoidCallback onDismiss;

  static String title(AppLocalizations l10n, {required bool kept}) =>
      kept ? l10n.pdfSplitRefusedTitleKept : l10n.pdfSplitRefusedTitle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final style = AppText.support.copyWith(color: colors.ink);
    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSizes.screenMargin,
        12,
        AppSizes.screenMargin,
        4,
      ),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: colors.error, width: AppSizes.errorBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              LineIcon(
                LineIcons.alert,
                color: colors.error,
                size: 20,
                fill: colors.background,
              ),
              Expanded(
                child: Text(
                  title(l10n, kept: kept),
                  style: style.copyWith(
                    color: colors.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          Text(refusalMessage(l10n, refusal), style: style),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: onDismiss,
              style: TextButton.styleFrom(
                foregroundColor: colors.ink,
                minimumSize: const Size.square(AppSizes.minTouch),
                padding: EdgeInsets.zero,
                textStyle: AppText.bodyStrong.copyWith(
                  decoration: TextDecoration.underline,
                ),
              ),
              child: Text(l10n.pdfSplitDismiss),
            ),
          ),
        ],
      ),
    );
  }
}
