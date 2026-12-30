import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/motion.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/dashed_border.dart';

/// Um lugar por foto enquanto a folha é procurada.
class ReadingGrid extends StatelessWidget {
  const ReadingGrid({super.key, required this.count});

  final int count;

  static const _sheetHeight = 120.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final line =
        MediaQuery.textScalerOf(context).scale(AppText.support.fontSize!) *
        AppText.support.height!;
    return SliverPadding(
      padding: const EdgeInsets.all(AppSizes.screenMargin),
      sliver: SliverGrid.builder(
        itemCount: count,
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 130,
          mainAxisExtent: _sheetHeight + line.ceilToDouble() + 8,
          crossAxisSpacing: 12,
          mainAxisSpacing: 16,
        ),
        itemBuilder: (context, index) => Semantics(
          container: true,
          label: l10n.scannerImportPhotoLabel(index + 1),
          excludeSemantics: true,
          child: Column(
            spacing: 8,
            children: [
              SizedBox(
                width: _sheetHeight / 1.414,
                height: _sheetHeight,
                child: CustomPaint(
                  painter: DashedBorderPainter(colors.control),
                  child: const Center(child: _Steps()),
                ),
              ),
              Text(
                '${index + 1}',
                style: AppText.support.copyWith(color: colors.secondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Andamento em blocos. Fica parado com "Reduzir Movimento".
class _Steps extends StatefulWidget {
  const _Steps();

  @override
  State<_Steps> createState() => _StepsState();
}

class _StepsState extends State<_Steps> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: AppMotion.progressCycle,
    animationBehavior: AnimationBehavior.preserve,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotionOf(context)) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final current = (_controller.value * AppMotion.progressSteps).floor();
        return Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            for (var i = 0; i < AppMotion.progressSteps; i++)
              DecoratedBox(
                decoration: BoxDecoration(
                  color: i == current ? colors.ink : colors.control,
                  borderRadius: BorderRadius.circular(2),
                ),
                child: const SizedBox.square(dimension: 8),
              ),
          ],
        );
      },
    );
  }
}
