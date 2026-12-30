import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/sharing/exported_files.dart';
import '../../../../core/sharing/file_sharer.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/motion.dart';
import '../../../../shared/theme/tokens.dart';
import '../../../../shared/widgets/action_area.dart';
import '../../../../shared/widgets/dashed_border.dart';
import '../../../../shared/widgets/line_icon.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/privacy_cover.dart';
import '../../../../shared/widgets/scaled_text.dart';
import '../../../../shared/widgets/secondary_button.dart';
import '../../../../shared/widgets/tool_header.dart';
import '../../domain/image_pdf_builder.dart';
import '../../domain/image_thumbnailer.dart';
import '../../domain/pdf_file_picker.dart';
import 'image_files.dart';
import 'images_icons.dart';
import 'images_list.dart';
import 'images_messages.dart';
import 'images_options.dart';
import 'images_progress.dart';
import 'images_ready.dart';
import 'images_state.dart';
import 'images_view_model.dart';

/// Escolher imagens, ordenar, criar o PDF e entregar o resultado.
class ImagesScreen extends StatelessWidget {
  const ImagesScreen({
    super.key,
    required this.picker,
    required this.builder,
    required this.sharer,
    required this.files,
    required this.thumbnailer,
    this.decode = decodeThumbnail,
    this.sizeOf = readFileSize,
    this.now = DateTime.now,
  });

  final PdfFilePicker picker;
  final ImagePdfBuilder builder;
  final FileSharer sharer;

  /// Onde o PDF gerado é descartado.
  final ExportedFiles files;
  final ImageThumbnailer thumbnailer;
  final ThumbnailDecoder decode;
  final FileSizeReader sizeOf;
  final DateTime Function() now;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ImagesViewModel(
        picker: picker,
        builder: builder,
        sharer: sharer,
        files: files,
        thumbnailer: thumbnailer,
        decode: decode,
        sizeOf: sizeOf,
        now: now,
      ),
      child: const _Images(),
    );
  }
}

/// Abaixo desta altura útil, a ação rola junto com o conteúdo.
const _minHeightForFixedAction = 420.0;

/// O andamento fica fixo mesmo com menos altura, para Cancelar não sumir.
const _minHeightForProgress = 300.0;

/// No "Pronto" a ação é uma só, e fica fixa em telas mais baixas.
const _minHeightForReadyAction = 240.0;

class _Images extends StatefulWidget {
  const _Images();

  @override
  State<_Images> createState() => _ImagesState();
}

class _ImagesState extends State<_Images> {
  late final ImagesViewModel _viewModel;
  final _scroll = ScrollController();

  /// Uma chave global por imagem: a lista troca a linha de lugar sem a recriar,
  /// e o foco do VoiceOver acompanha.
  final _rows = <int, GlobalKey>{};

  late ImagesState _previous;
  var _quarter = 0;

  /// Se a ação está presa no pé da tela, fora da rolagem.
  var _fixedAction = true;

  @override
  void initState() {
    super.initState();
    _viewModel = context.read<ImagesViewModel>()..addListener(_report);
    _previous = _viewModel.state;
  }

  @override
  void dispose() {
    _viewModel.removeListener(_report);
    _scroll.dispose();
    super.dispose();
  }

  void _announce(String message) => SemanticsService.sendAnnouncement(
    View.of(context),
    message,
    Directionality.of(context),
  );

  /// Diz ao VoiceOver o que mudou e traz para a vista o que surgiu.
  void _report() {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final state = _viewModel.state;
    final previous = _previous;
    _previous = state;

    switch (state) {
      case ImagesEditing(:final failure, :final whileGenerating, :final gaveUp):
        if (failure != null &&
            (previous is! ImagesEditing || previous.failure != failure)) {
          _announce(
            failureMessage(l10n, failure, whileGenerating: whileGenerating),
          );
          _showTop();
        } else if (previous is ImagesRunning && failure == null) {
          _announce(l10n.pdfImagesCancelled);
        } else if (previous is ImagesAdding && !gaveUp) {
          _reportAdded(l10n);
        }
      case ImagesAdding(:final copying):
        if (copying != null &&
            (previous is! ImagesAdding || previous.copying == null)) {
          _announce(l10n.pdfImagesCopying);
          _showAction();
        }
      case ImagesRunning():
        _reportRunning(l10n, state, previous);
      case ImagesReady(:final shareFailure):
        if (previous is! ImagesReady) {
          _announce(l10n.pdfImagesReady);
          _showTop();
        } else if (shareFailure != null && previous.shareFailure == null) {
          _announce(shareFailureMessage(l10n, shareFailure));
          _showTop();
        }
    }
  }

  /// Um anúncio só, ao fim da leitura: um segundo atropelaria o primeiro.
  void _reportAdded(AppLocalizations l10n) {
    final refusals = _viewModel.refusals;
    final count = _viewModel.items.length;
    if (refusals.isNotEmpty) {
      _announce(
        [
          ImagesRefused.title(l10n, refusals.length, othersStayed: count > 0),
          for (final refusal in refusals) refusalMessage(l10n, refusal),
        ].join(' '),
      );
      _showTop();
    } else if (count > 0) {
      _announce(l10n.pdfImagesCount(count));
    }
  }

  void _reportRunning(
    AppLocalizations l10n,
    ImagesRunning state,
    ImagesState previous,
  ) {
    final before = previous is ImagesRunning ? previous : null;
    if (before == null) _quarter = 0;
    if (!state.visible) return;
    if (state.cancelling) {
      if (!(before?.cancelling ?? false)) {
        _announce(_progressLabel(l10n, state));
      }
      return;
    }
    final appeared = !(before?.visible ?? false);
    switch (state.progress) {
      case PdfSaving():
        if (appeared || before?.progress is! PdfSaving) {
          _announce(l10n.pdfImagesSaving);
        }
      case final progress:
        final fraction = progress is PdfProcessing ? progress.fraction : 0.0;
        final quarter = (fraction * 4).floor();
        if (appeared || quarter > _quarter) {
          _announce(_progressLabel(l10n, state));
        }
        _quarter = quarter;
    }
    if (appeared) _showAction();
  }

  String _progressLabel(AppLocalizations l10n, ImagesRunning state) {
    if (state.cancelling) {
      return state.progress is PdfSaving
          ? l10n.pdfImagesCancellingSave
          : l10n.pdfImagesCancelling;
    }
    return switch (state.progress) {
      null => l10n.pdfImagesGenerating,
      PdfSaving() => l10n.pdfImagesSaving,
      PdfProcessing(:final completed, :final total) =>
        l10n.pdfImagesGeneratingCount(completed, total),
    };
  }

  void _showTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients || _scroll.offset <= 0) return;
      if (reduceMotionOf(context)) {
        _scroll.jumpTo(0);
      } else {
        _scroll.animateTo(0, duration: AppMotion.barMarker, curve: Curves.ease);
      }
    });
  }

  /// Onde a ação rola com o conteúdo, o andamento está no fim. A lista é
  /// montada aos poucos, e o fim só é conhecido depois de chegar perto dele.
  void _showAction([int tries = 4]) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients || _fixedAction) return;
      final position = _scroll.position;
      if (position.pixels >= position.maxScrollExtent) return;
      _scroll.jumpTo(position.maxScrollExtent);
      if (tries > 1) _showAction(tries - 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final viewModel = context.watch<ImagesViewModel>();
    final state = viewModel.state;
    return PopScope(
      // Voltar do "Pronto" é voltar à lista.
      canPop: state is! ImagesReady,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) viewModel.backToList();
      },
      child: PrivacyCover(
        // As imagens e os nomes não vão para a miniatura do iPhone.
        active:
            state is ImagesReady ||
            viewModel.items.isNotEmpty ||
            viewModel.refusals.isNotEmpty,
        child: Scaffold(
          body: Column(
            children: [
              _PdfHeader(title: l10n.pdfImagesTitle),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    // Com fonte grande a ação rola junto, menos o andamento:
                    // Cancelar fica sempre à vista.
                    final fixed = state is ImagesReady
                        ? constraints.maxHeight >= _minHeightForReadyAction
                        : _showsProgress(state)
                        ? constraints.maxHeight >= _minHeightForProgress
                        : AppTextScale.of(context) <
                                  AppTextScale.singleColumn &&
                              constraints.maxHeight >= _minHeightForFixedAction;
                    _fixedAction = fixed;
                    final action = ActionArea(child: _action(l10n, viewModel));
                    return Column(
                      children: [
                        Expanded(
                          child: CustomScrollView(
                            controller: _scroll,
                            slivers: [
                              ..._content(l10n, viewModel),
                              if (!fixed) SliverToBoxAdapter(child: action),
                            ],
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
        ),
      ),
    );
  }

  static bool _showsProgress(ImagesState state) => switch (state) {
    ImagesRunning(:final visible) => visible,
    ImagesAdding(:final copying) => copying != null,
    _ => false,
  };

  List<Widget> _content(AppLocalizations l10n, ImagesViewModel viewModel) {
    final state = viewModel.state;
    if (state is ImagesReady) {
      return [
        SliverToBoxAdapter(
          child: ImagesReadyContent(
            ready: state,
            name: viewModel.name,
            onRename: viewModel.rename,
          ),
        ),
      ];
    }
    final colors = context.colors;
    final items = viewModel.items;
    final refusals = viewModel.refusals;
    final locked = state is ImagesRunning && state.visible;
    final support = AppText.support.copyWith(color: colors.secondary);
    const side = EdgeInsets.symmetric(horizontal: AppSizes.screenMargin);
    return [
      SliverToBoxAdapter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (state case ImagesEditing(
              :final failure?,
              :final whileGenerating,
            ))
              Notice.error(
                failureMessage(l10n, failure, whileGenerating: whileGenerating),
                live: false,
              ),
            if (refusals.isNotEmpty)
              ImagesRefused(
                refusals: refusals,
                othersStayed: items.isNotEmpty,
                onDismiss: viewModel.dismissRefusals,
              ),
            if (items.isNotEmpty)
              Padding(
                padding: side.copyWith(top: 16, bottom: 4),
                child: Text(l10n.pdfImagesCount(items.length), style: support),
              )
            else
              const _Empty(),
          ],
        ),
      ),
      SliverPadding(
        // A alça e o tirar avançam na margem, como no desenho.
        padding: const EdgeInsets.symmetric(horizontal: 8),
        sliver: SliverReorderableList(
          itemCount: items.length,
          onReorderItem: viewModel.move,
          proxyDecorator: (child, _, _) => Material(
            color: colors.background,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.control),
              side: BorderSide(
                color: colors.ink,
                width: AppSizes.currentBorder,
              ),
            ),
            child: child,
          ),
          itemBuilder: (context, index) => ImageRow(
            key: _rows.putIfAbsent(items[index].id, GlobalKey.new),
            item: items[index],
            index: index,
            count: items.length,
            locked: locked,
            thumbnails: viewModel.thumbnails,
            onMove: (to) {
              final name = items[index].name;
              if (!viewModel.move(index, to)) return;
              _announce(
                l10n.pdfImagesMoved(isolated(name), to + 1, items.length),
              );
            },
            onRemove: () {
              final item = items[index];
              if (!viewModel.remove(item.id)) return;
              _announce(l10n.pdfImagesRemoved(isolated(item.name)));
            },
          ),
        ),
      ),
      if (items.isNotEmpty)
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!locked)
                Padding(
                  padding: side.copyWith(top: 8),
                  child: _AddButtons(
                    // Ocupado, não há o que escolher.
                    onAdd: switch (state) {
                      ImagesAdding(slow: true) => null,
                      ImagesAdding(copying: _?) => null,
                      _ => viewModel.addImages,
                    },
                  ),
                ),
              if (locked)
                Notice.neutral(l10n.pdfImagesCancelNote, info: true)
              else
                Padding(
                  padding: side.copyWith(top: 14),
                  child: Text(l10n.pdfImagesOrderNote, style: support),
                ),
              PageSizeOptions(
                selected: viewModel.pageSize,
                onSelected: locked ? null : viewModel.setPageSize,
              ),
              Notice.neutral(l10n.pdfImagesMetadata, info: true),
              const SizedBox(height: 8),
            ],
          ),
        ),
    ];
  }

  Widget _action(AppLocalizations l10n, ImagesViewModel viewModel) {
    final items = viewModel.items;
    final empty = items.isEmpty;
    final label = empty
        ? l10n.pdfImagesAction
        : l10n.pdfImagesActionCount(items.length);
    final create = PrimaryButton(
      label: label,
      onPressed: viewModel.canGenerate ? viewModel.generate : null,
    );
    // Ocupado, o ViewModel ignora o toque.
    final choose = Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 10,
      children: [
        PrimaryButton(
          label: l10n.pdfImagesChooseGallery,
          onPressed: () => viewModel.addImages(ImageOrigin.gallery),
        ),
        SecondaryButton(
          label: l10n.pdfImagesChooseFiles,
          onPressed: () => viewModel.addImages(ImageOrigin.files),
        ),
      ],
    );
    switch (viewModel.state) {
      case ImagesAdding(:final copying?):
        return ImagesProgress(
          label: l10n.pdfImagesCopying,
          fraction: copying.fraction,
          onCancel: viewModel.cancelAdding,
        );
      case ImagesAdding(slow: true):
        return PrimaryButton(
          label: l10n.pdfImagesReading,
          onPressed: null,
          busy: true,
        );
      case ImagesAdding():
        return empty ? choose : create;
      case ImagesEditing(:final whileGenerating):
        if (empty) return choose;
        if (whileGenerating && viewModel.canGenerate) {
          return PrimaryButton(
            label: l10n.pdfImagesRetry,
            onPressed: viewModel.generate,
          );
        }
        return create;
      case ImagesRunning(visible: false):
        // Nos primeiros 300 ms, nada muda; um segundo toque é ignorado.
        return PrimaryButton(label: label, onPressed: viewModel.generate);
      case final ImagesRunning running:
        final progress = running.progress;
        return ImagesProgress(
          label: _progressLabel(l10n, running),
          fraction: switch (progress) {
            PdfSaving() => null,
            PdfProcessing(:final fraction) => fraction,
            null => 0,
          },
          onCancel: running.cancelling ? null : viewModel.cancelGeneration,
        );
      case ImagesReady(share: ImagesShare.done):
        return PrimaryButton(
          label: l10n.pdfImagesDone,
          onPressed: null,
          done: true,
        );
      case ImagesReady():
        return PrimaryButton(
          label: l10n.pdfImagesShare,
          onPressed: viewModel.name.trim().isEmpty ? null : viewModel.share,
        );
    }
  }
}

/// "Da galeria" e "Dos arquivos", lado a lado ou, com fonte grande, em coluna.
class _AddButtons extends StatelessWidget {
  const _AddButtons({required this.onAdd});

  /// Sem valor, os botões ficam desligados.
  final ValueChanged<ImageOrigin>? onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget button(String label, ImageOrigin origin) => switch (onAdd) {
      final add? => SecondaryButton(label: label, onPressed: () => add(origin)),
      null => _DisabledButton(label),
    };
    final buttons = [
      button(l10n.pdfImagesAddGallery, ImageOrigin.gallery),
      button(l10n.pdfImagesAddFiles, ImageOrigin.files),
    ];
    if (AppTextScale.of(context) >= AppTextScale.singleColumn) {
      return Column(spacing: AppSizes.choiceGap, children: buttons);
    }
    return Row(
      spacing: AppSizes.choiceGap,
      children: [for (final button in buttons) Expanded(child: button)],
    );
  }
}

/// O botão de contorno desligado, que o componente comum não tem.
class _DisabledButton extends StatelessWidget {
  const _DisabledButton(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: false,
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: AppSizes.buttonHeight),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: colors.disabled,
            borderRadius: BorderRadius.circular(AppRadii.control),
          ),
          child: Center(
            heightFactor: 1,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: AppText.button.copyWith(color: colors.secondary),
            ),
          ),
        ),
      ),
    );
  }
}

/// O cabeçalho comum na cor do PDF.
class _PdfHeader extends StatelessWidget {
  const _PdfHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final pdf = AppColors(
      background: colors.background,
      ink: colors.ink,
      secondary: colors.secondary,
      line: colors.line,
      control: colors.control,
      soft: colors.soft,
      error: colors.error,
      plate: colors.pdfPlate,
      pdfPlate: colors.pdfPlate,
      onPlate: colors.onPlate,
      shortcut: colors.shortcut,
      onShortcut: colors.onShortcut,
      disabled: colors.disabled,
      glass: colors.glass,
      opaqueBar: colors.opaqueBar,
    );
    return Theme(
      data: Theme.of(context).copyWith(extensions: [pdf]),
      child: ToolHeader(title: title),
    );
  }
}

/// A folha tracejada de quando nada foi escolhido.
class _Empty extends StatelessWidget {
  const _Empty();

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
                  imagesIcon,
                  color: colors.secondary,
                  size: AppSizes.largeIcon,
                ),
              ),
            ),
          ),
          const SizedBox(height: 22),
          ScaledText(
            l10n.pdfImagesEmptyTitle,
            style: AppText.headline.copyWith(color: colors.ink),
            maxScale: AppTextScale.large,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.pdfImagesEmptyMessage,
            style: AppText.support.copyWith(color: colors.secondary),
          ),
        ],
      ),
    );
  }
}
