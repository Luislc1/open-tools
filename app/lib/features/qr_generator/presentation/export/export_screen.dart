import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/scaled_text.dart';
import '../../../../shared/widgets/secondary_button.dart';
import '../../../../shared/widgets/tool_header.dart';
import '../../domain/exported_files.dart';
import '../../domain/file_sharer.dart';
import '../../domain/qr_appearance_check.dart';
import '../../domain/qr_content.dart';
import '../../domain/qr_exporter.dart';
import '../../domain/qr_readability_checker.dart';
import '../../domain/qr_style.dart';
import '../form/qr_form_view_model.dart';
import '../preview/contrast_message.dart';
import '../preview/qr_preview.dart';
import 'export_option.dart';
import 'export_view_model.dart';

/// Escolher formato e largura e entregar o arquivo à folha do iOS.
class ExportScreen extends StatelessWidget {
  const ExportScreen({
    super.key,
    required this.data,
    required this.exporter,
    required this.checker,
    required this.appearance,
    required this.sharer,
    required this.files,
    this.onExported,
  });

  final QrFormResult data;
  final QrExporter exporter;

  /// Confere o PNG criado.
  final QrReadabilityChecker checker;

  /// Confere a aparência quando o arquivo é SVG.
  final QrAppearanceCheck appearance;
  final FileSharer sharer;

  /// Onde os arquivos usados são descartados.
  final ExportedFiles files;

  /// Chamado depois de salvar ou enviar. `false` se o código deveria ter ido
  /// para o histórico e não foi.
  final Future<bool> Function()? onExported;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ExportViewModel(
        data: data,
        exporter: exporter,
        checker: checker,
        appearance: appearance,
        sharer: sharer,
        files: files,
        onExported: onExported,
      ),
      child: const _Export(),
    );
  }
}

/// Abaixo desta altura útil, a ação rola junto com o conteúdo.
const _minHeightForFixedAction = 420.0;

class _Export extends StatefulWidget {
  const _Export();

  @override
  State<_Export> createState() => _ExportState();
}

class _ExportState extends State<_Export> {
  late final ExportViewModel _viewModel;

  /// Onde aparecem os avisos de resultado, para rolar até eles.
  final _result = GlobalKey();
  ExportState? _last;

  @override
  void initState() {
    super.initState();
    _viewModel = context.read<ExportViewModel>()..addListener(_reveal);
  }

  @override
  void dispose() {
    _viewModel.removeListener(_reveal);
    super.dispose();
  }

  /// Um erro fora da vista é trazido para ela.
  void _reveal() {
    final state = _viewModel.state;
    if (state == _last) return;
    _last = state;
    if (state is! ExportFailed && state is! ExportUnreadable) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _result.currentContext;
      if (!mounted || target == null) return;
      Scrollable.ensureVisible(
        target,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final viewModel = context.watch<ExportViewModel>();
    return Scaffold(
      body: Column(
        children: [
          ToolHeader(title: l10n.exportTitle),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final large =
                    AppTextScale.of(context) >= AppTextScale.singleColumn;
                final fixed =
                    !large && constraints.maxHeight >= _minHeightForFixedAction;
                final action = _actions(l10n, viewModel);
                return Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ..._content(l10n, viewModel),
                            if (!fixed) action,
                          ],
                        ),
                      ),
                    ),
                    if (fixed) action,
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _content(AppLocalizations l10n, ExportViewModel viewModel) {
    const side = EdgeInsets.symmetric(horizontal: AppSizes.screenMargin);
    final data = viewModel.data;
    final style = data.style;
    final state = viewModel.state;
    final locked = viewModel.busy;
    final colors = context.colors;
    final labelStyle = AppText.support.copyWith(color: colors.secondary);
    final content = data.content;
    final contrast = style.contrast;
    return [
      Padding(
        padding: side.copyWith(top: 16, bottom: 16),
        child: _Summary(data: data),
      ),
      Padding(
        padding: side.copyWith(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSizes.choiceGap,
          children: [
            Text(l10n.exportFormat, style: labelStyle),
            for (final (format, label) in [
              (QrExportFormat.png, l10n.exportPng),
              (QrExportFormat.svg, l10n.exportSvg),
            ])
              ExportOption(
                label: label,
                selected: viewModel.format == format,
                onTap: locked ? null : () => viewModel.selectFormat(format),
              ),
          ],
        ),
      ),
      // O SVG não tem largura a escolher.
      if (viewModel.format == QrExportFormat.png)
        Padding(
          padding: side,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSizes.choiceGap,
            children: [
              Text(l10n.exportWidth, style: labelStyle),
              _Widths(viewModel: viewModel),
              Text(l10n.exportPrintNote, style: labelStyle),
            ],
          ),
        ),
      if (content is WifiContent && content.security != WifiSecurity.open)
        Notice.neutral(l10n.exportWifiWarning, info: true),
      if (contrast is! GoodContrast)
        Notice.error(contrastMessage(l10n, contrast), live: false),
      if (viewModel.readingUnavailable)
        Notice.neutral(l10n.qrReadingUnavailable, live: true),
      if (viewModel.historyFailed) Notice.error(l10n.exportHistoryFailed),
      if (state is ExportPreparing && state.slow)
        Notice.neutral(l10n.exportCancelNote),
      KeyedSubtree(
        key: _result,
        child: switch (state) {
          ExportUnreadable() => Notice.error(l10n.qrReadingFailed),
          ExportFailed(:final failure) => Notice.error(switch (failure) {
            ExportFailure.outOfSpace => l10n.exportOutOfSpace,
            ExportFailure.invalidLogo => l10n.exportInvalidLogo,
            ExportFailure.write => l10n.exportWriteFailed,
            ExportFailure.share => l10n.exportShareFailed,
          }),
          _ => const SizedBox.shrink(),
        },
      ),
      const SizedBox(height: 8),
    ];
  }

  Widget _actions(AppLocalizations l10n, ExportViewModel viewModel) {
    final state = viewModel.state;
    final format = viewModel.format.name.toUpperCase();
    final safe = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSizes.screenMargin,
        10,
        AppSizes.screenMargin,
        max(AppSizes.actionMinBottom, safe + AppSizes.actionAboveSafeArea),
      ),
      child: switch (state) {
        ExportUnreadable() => Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 10,
          children: [
            PrimaryButton(
              label: l10n.exportAdjust,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            SecondaryButton(
              label: l10n.exportAnyway,
              onPressed: viewModel.exportAnyway,
            ),
          ],
        ),
        ExportPreparing(slow: true) => PrimaryButton(
          label: l10n.exportPreparing(format),
          onPressed: null,
          busy: true,
        ),
        ExportDone() => PrimaryButton(
          label: l10n.exportDone,
          onPressed: null,
          done: true,
        ),
        ExportFailed() => PrimaryButton(
          label: l10n.exportRetry,
          onPressed: viewModel.export,
        ),
        // Nos primeiros 300 ms e com a folha aberta, o botão não muda; o
        // ViewModel ignora um segundo toque.
        ExportIdle() || ExportPreparing() || ExportSharing() => PrimaryButton(
          label: l10n.exportShare,
          onPressed: viewModel.export,
        ),
      },
    );
  }
}

/// O código e o que ele é.
class _Summary extends StatelessWidget {
  const _Summary({required this.data});

  final QrFormResult data;

  static const _side = 132.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final large = AppTextScale.of(context) >= AppTextScale.singleColumn;
    final content = data.content;
    final scaler = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: AppTextScale.large);
    final (kind, label) = switch (content) {
      WifiContent(:final security, :final ssid) => (
        switch (security) {
          WifiSecurity.wpa => l10n.exportKindWifi(l10n.qrSecurityWpa),
          WifiSecurity.wep => l10n.exportKindWifi(l10n.qrSecurityWep),
          WifiSecurity.open => l10n.exportKindWifiOpen,
        },
        l10n.qrPreviewWifi(ssid),
      ),
      LinkContent() => (l10n.historyTypeLink, l10n.qrPreviewLink),
      TextContent() => (l10n.historyTypeText, l10n.qrPreviewText),
      ContactContent() => (l10n.historyTypeContact, l10n.qrPreviewContact),
    };
    final code = SizedBox.square(
      dimension: _side,
      child: QrPreview(
        matrix: data.matrix,
        style: data.style,
        semanticLabel: label,
      ),
    );
    final names = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Text(
          content.title,
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
          textScaler: scaler,
          style: scaledStyle(
            AppText.headline,
            scaler,
          ).copyWith(color: context.colors.ink),
        ),
        Text(
          kind,
          style: AppText.support.copyWith(color: context.colors.secondary),
        ),
      ],
    );
    if (large) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [code, names],
      );
    }
    return Row(
      spacing: 16,
      children: [
        code,
        Expanded(child: names),
      ],
    );
  }
}

/// As larguras, em duas colunas; em uma, quando o texto não cabe em duas.
class _Widths extends StatelessWidget {
  const _Widths({required this.viewModel});

  final ExportViewModel viewModel;

  static const _minColumn = 140.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final half = (constraints.maxWidth - AppSizes.choiceGap) / 2;
        final columns =
            half >= MediaQuery.textScalerOf(context).scale(_minColumn) ? 2 : 1;
        final width = columns == 2 ? half : constraints.maxWidth;
        return Wrap(
          spacing: AppSizes.choiceGap,
          runSpacing: AppSizes.choiceGap,
          children: [
            for (final MapEntry(key: pixels, value: cm) in exportWidths.entries)
              SizedBox(
                width: width,
                child: ExportOption(
                  label: l10n.exportWidthOption('$pixels'),
                  detail: l10n.exportPrintSize(cm),
                  selected: viewModel.width == pixels,
                  onTap: viewModel.busy
                      ? null
                      : () => viewModel.selectWidth(pixels),
                ),
              ),
          ],
        );
      },
    );
  }
}
