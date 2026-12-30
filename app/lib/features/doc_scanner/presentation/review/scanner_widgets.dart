import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/module/tool_module.dart';
import '../../../../core/failure.dart';
import '../../../../core/result.dart';
import '../../../../shared/theme/motion.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/dashed_border.dart';
import '../../../../shared/widgets/line_icon.dart';
import '../../../../shared/widgets/pressable.dart';
import '../../../../shared/widgets/scaled_text.dart';
import '../../../../shared/widgets/tool_header.dart';
import '../../domain/scan_page.dart';
import 'page_previews.dart';

const scannerSide = EdgeInsets.symmetric(horizontal: AppSizes.screenMargin);

/// Abaixo desta altura útil, ou com fonte grande, a ação rola com o conteúdo.
const scannerMinHeightForFixedAction = 420.0;

void announce(BuildContext context, String message) =>
    SemanticsService.sendAnnouncement(
      View.of(context),
      message,
      Directionality.of(context),
    );

/// O cabeçalho comum na cor do digitalizador.
class ScannerHeader extends StatelessWidget {
  const ScannerHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final scanner = AppColors(
      background: colors.background,
      ink: colors.ink,
      secondary: colors.secondary,
      line: colors.line,
      control: colors.control,
      soft: colors.soft,
      error: colors.error,
      plate: colors.scannerPlate,
      pdfPlate: colors.pdfPlate,
      scannerPlate: colors.scannerPlate,
      onPlate: colors.onPlate,
      shortcut: colors.shortcut,
      onShortcut: colors.onShortcut,
      disabled: colors.disabled,
      glass: colors.glass,
      opaqueBar: colors.opaqueBar,
    );
    return Theme(
      data: Theme.of(context).copyWith(extensions: [scanner]),
      child: ToolHeader(title: title),
    );
  }
}

/// Cabeçalho, conteúdo com rolagem e a ação, presa no pé quando cabe.
class ScannerBody extends StatelessWidget {
  const ScannerBody({
    super.key,
    required this.title,
    required this.slivers,
    this.action,
    this.controller,
    this.keepActionFixed = false,
  });

  final String title;
  final List<Widget> slivers;
  final Widget? action;
  final ScrollController? controller;

  /// Com andamento, Cancelar fica sempre à vista, em qualquer altura.
  final bool keepActionFixed;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          ScannerHeader(title: title),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final fixed =
                    keepActionFixed ||
                    AppTextScale.of(context) < AppTextScale.singleColumn &&
                        constraints.maxHeight >= scannerMinHeightForFixedAction;
                return Column(
                  children: [
                    Expanded(
                      child: CustomScrollView(
                        controller: controller,
                        slivers: [
                          ...slivers,
                          if (!fixed && action != null)
                            SliverToBoxAdapter(child: action),
                        ],
                      ),
                    ),
                    // Se nem a ação couber, ela rola e o pé fica à vista.
                    if (fixed && action != null)
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: constraints.maxHeight,
                        ),
                        child: SingleChildScrollView(
                          reverse: true,
                          child: action,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// A folha tracejada dos estados sem páginas e sem câmera.
class ScannerEmpty extends StatelessWidget {
  const ScannerEmpty({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.child,
  });

  final ToolIcon icon;
  final String title;
  final String message;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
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
                  icon,
                  color: colors.secondary,
                  size: AppSizes.largeIcon,
                ),
              ),
            ),
          ),
          const SizedBox(height: 22),
          Semantics(
            header: true,
            child: ScaledText(
              title,
              style: AppText.headline.copyWith(color: colors.ink),
              maxScale: AppTextScale.large,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: AppText.support.copyWith(color: colors.secondary),
          ),
          ?child,
        ],
      ),
    );
  }
}

/// Um botão de contorno com o ícone antes do nome. Sem valor, fica desligado.
class IconOutlineButton extends StatelessWidget {
  const IconOutlineButton({
    super.key,
    this.icon,
    required this.label,
    required this.onPressed,
    this.below = false,
    this.semanticLabel,
  });

  final ToolIcon? icon;
  final String label;
  final VoidCallback? onPressed;

  /// O nome embaixo do ícone, como na barra de ferramentas.
  final bool below;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final enabled = onPressed != null;
    final color = enabled ? colors.ink : colors.secondary;
    final content = [
      if (icon case final icon?) LineIcon(icon, color: color),
      Flexible(
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: (below ? AppText.shortcut : AppText.button).copyWith(
            color: color,
          ),
          textScaler: below
              ? MediaQuery.textScalerOf(context)
                    .clamp(maxScaleFactor: AppTextScale.large)
              : null,
        ),
      ),
    ];
    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      label: semanticLabel ?? label,
      onTap: onPressed,
      excludeSemantics: true,
      child: Pressable(
        color: enabled ? colors.background : colors.disabled,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          side: enabled
              ? BorderSide(color: colors.control, width: AppSizes.outlineBorder)
              : BorderSide.none,
        ),
        onTap: onPressed,
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: AppSizes.buttonHeight),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Center(
            heightFactor: 1,
            child: below
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 3,
                    children: content,
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 8,
                    children: content,
                  ),
          ),
        ),
      ),
    );
  }
}

/// Dois lado a lado, na mesma altura, ou em coluna.
class ScannerPair extends StatelessWidget {
  const ScannerPair({
    super.key,
    required this.first,
    required this.second,
    this.stacked,
  });

  final Widget first;
  final Widget second;

  /// Sem valor, empilha com fonte grande.
  final bool? stacked;

  @override
  Widget build(BuildContext context) {
    final column =
        stacked ?? AppTextScale.of(context) >= AppTextScale.singleColumn;
    if (column) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSizes.choiceGap,
        children: [first, second],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSizes.choiceGap,
        children: [
          Expanded(child: first),
          Expanded(child: second),
        ],
      ),
    );
  }
}

/// A prévia de uma página, já girada. A página é clara nos dois temas, porque é
/// o documento.
class PagePreview extends StatefulWidget {
  const PagePreview({
    super.key,
    required this.previews,
    required this.page,
    required this.side,
    this.failureChild,
    this.loadingChild,
  });

  final PagePreviews previews;
  final ScanPage page;
  final int side;

  /// O que mostrar no lugar do ícone quando a prévia falha.
  final Widget Function(ScanFailureView view)? failureChild;
  final Widget? loadingChild;

  @override
  State<PagePreview> createState() => _PagePreviewState();
}

/// A falha de uma prévia e como pedir de novo.
typedef ScanFailureView = ({Failure failure, VoidCallback retry});

class _PagePreviewState extends State<PagePreview>
    with SingleTickerProviderStateMixin {
  static const _turn = Duration(milliseconds: 200);

  late final _rotation = AnimationController(
    vsync: this,
    duration: _turn,
    value: 1,
    // Quem decide se anima é [reduceMotionOf].
    animationBehavior: AnimationBehavior.preserve,
  );

  /// De que lado veio o último giro: 1 é no sentido horário.
  var _from = 0;
  late PreviewKey _key;
  late ValueListenable<Result<Uint8List>?> _image;

  @override
  void initState() {
    super.initState();
    _show();
  }

  void _show() {
    _key = PagePreviews.keyOf(widget.page, widget.side);
    _image = widget.previews.show(widget.page, widget.side);
  }

  @override
  void didUpdateWidget(PagePreview old) {
    super.didUpdateWidget(old);
    final turned = (widget.page.quarterTurns - old.page.quarterTurns) % 4;
    if (turned != 0 && widget.page.id == old.page.id) {
      _from = turned == 3 ? -1 : turned;
      if (reduceMotionOf(context)) {
        _rotation.value = 1;
      } else {
        _rotation.forward(from: 0);
      }
    }
    if (PagePreviews.keyOf(widget.page, widget.side) != _key) {
      final previous = _key;
      _show();
      widget.previews.hide(previous);
    }
  }

  @override
  void dispose() {
    widget.previews.hide(_key);
    _rotation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final border = Border.all(color: colors.control);
    Widget sheet(Widget child) => AspectRatio(
      aspectRatio: 1 / 1.414,
      child: DecoratedBox(
        decoration: BoxDecoration(color: colors.shortcut, border: border),
        child: Center(child: child),
      ),
    );
    return AnimatedBuilder(
      animation: _rotation,
      builder: (context, child) => Transform.rotate(
        angle:
            -_from * pi / 2 * (1 - Curves.easeOut.transform(_rotation.value)),
        child: child,
      ),
      child: Center(
        child: ValueListenableBuilder(
          valueListenable: _image,
          builder: (context, result, _) => switch (result) {
            null =>
              widget.loadingChild ??
                  sheet(LineIcon(LineIcons.image, color: colors.onShortcut)),
            Err(:final failure) =>
              widget.failureChild?.call((
                    failure: failure,
                    retry: () => widget.previews.retry(_key),
                  )) ??
                  sheet(LineIcon(LineIcons.alert, color: colors.onShortcut)),
            Ok(:final value) => RotatedBox(
              quarterTurns: widget.page.quarterTurns,
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(border: border),
                child: Image.memory(
                  value,
                  gaplessPlayback: true,
                  errorBuilder: (_, _, _) => sheet(
                    LineIcon(LineIcons.alert, color: colors.onShortcut),
                  ),
                ),
              ),
            ),
          },
        ),
      ),
    );
  }
}
