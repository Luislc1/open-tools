import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/dashed_border.dart';
import '../../../../shared/widgets/line_icon.dart';
import '../../../../shared/widgets/scaled_text.dart';
import '../../domain/pdf_reader.dart';
import 'organize_messages.dart';
import 'organize_state.dart';

const _side = EdgeInsets.symmetric(horizontal: AppSizes.screenMargin);

ButtonStyle _linkStyle(AppColors colors) => TextButton.styleFrom(
  foregroundColor: colors.ink,
  minimumSize: const Size.square(AppSizes.minTouch),
  padding: EdgeInsets.zero,
  textStyle: AppText.bodyStrong.copyWith(decoration: TextDecoration.underline),
);

/// O arquivo escolhido: nome, páginas e tamanho, Trocar.
class OrganizeFileCard extends StatelessWidget {
  const OrganizeFileCard({
    super.key,
    required this.name,
    this.source,
    this.onChange,
  });

  final String name;

  /// Sem valor, o arquivo ainda está sendo lido.
  final PdfSource? source;

  /// Sem valor, a ação de trocar some.
  final VoidCallback? onChange;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final large = AppTextScale.of(context) >= AppTextScale.singleColumn;
    final source = this.source;
    final details = source == null
        ? l10n.pdfOrganizeReadingFile
        : l10n.pdfOrganizeDetails(
            source.pageCount,
            megabytes(source.sizeInBytes),
          );
    final tags = [
      if (source != null) ...[
        if (source.features.contains(PdfFeature.signature))
          l10n.pdfOrganizeSigned,
        if (source.features.contains(PdfFeature.form)) l10n.pdfOrganizeForm,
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
            label: l10n.pdfOrganizeChangeLabel,
            excludeSemantics: true,
            onTap: onChange,
            child: TextButton(
              onPressed: onChange,
              style: _linkStyle(colors),
              child: Text(l10n.pdfOrganizeChange),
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
                ExcludeSemantics(
                  child: LineIcon(LineIcons.pdf, color: colors.secondary),
                ),
                Expanded(child: text),
                ?change,
              ],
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

/// A faixa "Antes de gerar": só o que este arquivo pode perder.
class OrganizeLosses extends StatelessWidget {
  const OrganizeLosses({super.key, required this.lines});

  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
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
              l10n.pdfOrganizeBefore,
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
class OrganizeRefused extends StatelessWidget {
  const OrganizeRefused({
    super.key,
    required this.refusal,
    required this.kept,
    required this.onDismiss,
  });

  final OrganizeRefusal refusal;

  /// Se o arquivo anterior continua na tela.
  final bool kept;
  final VoidCallback onDismiss;

  static String title(AppLocalizations l10n, {required bool kept}) =>
      kept ? l10n.pdfOrganizeRefusedTitleKept : l10n.pdfOrganizeRefusedTitle;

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
              style: _linkStyle(colors),
              child: Text(l10n.pdfOrganizeDismiss),
            ),
          ),
        ],
      ),
    );
  }
}

/// A folha tracejada de quando nada foi escolhido.
class OrganizeEmpty extends StatelessWidget {
  const OrganizeEmpty({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.screenMargin,
        28,
        AppSizes.screenMargin,
        12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CustomPaint(
            painter: DashedBorderPainter(colors.control),
            child: SizedBox(
              width: 92,
              height: 120,
              child: Center(
                child: LineIcon(
                  LineIcons.pdf,
                  color: colors.secondary,
                  size: AppSizes.largeIcon,
                ),
              ),
            ),
          ),
          const SizedBox(height: 22),
          ScaledText(
            l10n.pdfOrganizeEmptyTitle,
            style: AppText.headline.copyWith(color: colors.ink),
            maxScale: AppTextScale.large,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.pdfOrganizeEmptyMessage,
            style: AppText.support.copyWith(color: colors.secondary),
          ),
        ],
      ),
    );
  }
}
