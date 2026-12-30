import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/labeled_field.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/scaled_text.dart';
import 'images_messages.dart';
import 'images_state.dart';

/// O arquivo criado e o nome com que ele sai.
class ImagesReadyContent extends StatefulWidget {
  const ImagesReadyContent({
    super.key,
    required this.ready,
    required this.name,
    required this.onRename,
  });

  final ImagesReady ready;
  final String name;
  final ValueChanged<String> onRename;

  @override
  State<ImagesReadyContent> createState() => _ImagesReadyContentState();
}

class _ImagesReadyContentState extends State<ImagesReadyContent> {
  late final _controller = TextEditingController(text: widget.name);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final large = AppTextScale.of(context) >= AppTextScale.singleColumn;
    final ImagesReady(:pageCount, :sizeInBytes, :shareFailure) = widget.ready;
    final summary = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Semantics(
          header: true,
          child: ScaledText(
            l10n.pdfImagesReady,
            style: AppText.headline.copyWith(color: colors.ink),
            maxScale: AppTextScale.large,
          ),
        ),
        Text(
          sizeInBytes == null
              ? l10n.pdfImagesPages(pageCount)
              : l10n.pdfImagesDetails(pageCount, megabytes(sizeInBytes)),
          style: AppText.support.copyWith(color: colors.secondary),
        ),
      ],
    );
    final sheets = ExcludeSemantics(
      child: CustomPaint(
        size: const Size(84, 110),
        painter: _Sheets(
          paper: colors.shortcut,
          border: colors.control,
          text: colors.control,
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // No topo, para aparecer mesmo em tela pequena e com fonte grande.
        if (shareFailure != null)
          Notice.error(shareFailureMessage(l10n, shareFailure), live: false),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.screenMargin,
            20,
            AppSizes.screenMargin,
            18,
          ),
          child: large
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 16,
                  children: [sheets, summary],
                )
              : Row(
                  spacing: 16,
                  children: [
                    sheets,
                    Expanded(child: summary),
                  ],
                ),
        ),
        LabeledField(
          // O aviso acima não recria o campo.
          key: const ValueKey('nome'),
          label: l10n.pdfImagesFileName,
          controller: _controller,
          autocorrect: false,
          textInputAction: TextInputAction.done,
          onChanged: widget.onRename,
          errorText: widget.name.trim().isEmpty
              ? l10n.pdfImagesFileNameEmpty
              : null,
          trailing: ExcludeSemantics(
            child: Text(
              '.pdf',
              style: AppText.body.copyWith(color: colors.secondary),
            ),
          ),
        ),
        Notice.neutral(l10n.pdfImagesNotKept, info: true),
        const SizedBox(height: 8),
      ],
    );
  }
}

/// Duas folhas, uma sobre a outra.
class _Sheets extends CustomPainter {
  const _Sheets({
    required this.paper,
    required this.border,
    required this.text,
  });

  final Color paper;
  final Color border;
  final Color text;

  @override
  void paint(Canvas canvas, Size size) {
    for (final origin in const [Offset(13.5, 0.5), Offset(0.5, 11.5)]) {
      final sheet = RRect.fromRectAndRadius(
        origin & const Size(69, 98),
        const Radius.circular(2),
      );
      canvas.drawRRect(sheet, Paint()..color = paper);
      canvas.drawRRect(
        sheet,
        Paint()
          ..color = border
          ..style = PaintingStyle.stroke,
      );
    }
    for (var line = 0; line < 9; line++) {
      canvas.drawRect(
        Rect.fromLTWH(8.5, 22.0 + line * 9, line % 3 == 2 ? 40 : 54, 2.6),
        Paint()..color = text,
      );
    }
  }

  @override
  bool shouldRepaint(_Sheets old) =>
      old.paper != paper || old.border != border || old.text != text;
}
