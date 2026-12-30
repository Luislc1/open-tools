import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/result.dart';
import '../../../../core/sharing/exported_files.dart';
import '../../../../core/sharing/file_sharer.dart';
import '../../../../shared/theme/tokens.dart';
import '../../domain/image_pdf_builder.dart';
import '../../domain/image_thumbnailer.dart';
import '../../domain/pdf_file_picker.dart';
import 'image_files.dart';
import 'image_thumbnails.dart';
import 'images_state.dart';

/// A tela de imagens para PDF. Os nomes dos arquivos nunca vão para log.
class ImagesViewModel extends ChangeNotifier {
  ImagesViewModel({
    required this._picker,
    required this._builder,
    required this._sharer,
    required this._files,
    required ImageThumbnailer thumbnailer,
    ThumbnailDecoder decode = decodeThumbnail,
    this._sizeOf = readFileSize,
    this._sharedFileGrace = const Duration(minutes: 10),
    this._now = DateTime.now,
  }) : thumbnails = ImageThumbnails(thumbnailer, decode: decode);

  /// Antes disso, nenhum andamento aparece.
  static const progressDelay = Duration(milliseconds: 300);

  final PdfFilePicker _picker;
  final ImagePdfBuilder _builder;
  final FileSharer _sharer;
  final ExportedFiles _files;
  final FileSizeReader _sizeOf;
  final ImageThumbnails thumbnails;

  /// Quanto [ExportedFiles.discardLater] mantém um arquivo entregue.
  final Duration _sharedFileGrace;
  final DateTime Function() _now;

  final _items = <ImageItem>[];
  final _refusals = <ImageRefusal>[];
  ImagesState _state = const ImagesEditing();
  ImagePageSize _pageSize = ImagePageSize.a4;
  String _name = '';

  /// O nome digitado vale para a nova tentativa de gerar o mesmo PDF.
  bool _keepName = false;
  int _nextId = 0;

  /// A leitura em andamento. Sem valor, nada está sendo lido.
  Object? _reading;
  bool _disposed = false;

  PdfCancellation? _pickCancellation;
  PdfCancellation? _cancellation;

  /// A geração em andamento. As cópias só são apagadas depois dela.
  Future<void> _generation = Future.value();

  Timer? _slow;
  Timer? _done;

  /// Até quando o arquivo entregue fica no aparelho.
  DateTime? _expiresAt;

  List<ImageItem> get items => List.unmodifiable(_items);
  List<ImageRefusal> get refusals => List.unmodifiable(_refusals);
  ImagesState get state => _state;
  ImagePageSize get pageSize => _pageSize;

  /// O nome do arquivo gerado, sem a extensão, como está no campo.
  String get name => _name;

  bool get canGenerate =>
      _items.isNotEmpty && _items.every((item) => item.image != null);

  Future<void> addImages(ImageOrigin origin) async {
    if (_disposed || _state is! ImagesEditing) return;
    final cancellation = _pickCancellation = PdfCancellation();
    _set(const ImagesAdding());

    PdfProcessing? copying;
    var copyVisible = false;
    final result = await _picker.pickImages(
      origin,
      cancellation: cancellation,
      onProgress: (progress) {
        if (progress is! PdfProcessing || _state is! ImagesAdding) return;
        copying = progress;
        if (copyVisible) {
          _set(ImagesAdding(copying: copying));
        } else {
          _slow ??= Timer(progressDelay, () {
            copyVisible = true;
            _set(ImagesAdding(copying: copying));
          });
        }
      },
    );
    _stopSlow();

    switch (result) {
      case Ok(:final value):
        if (_disposed) return _picker.discard(value);
        await _read(value);
      case Err(:final failure):
        _set(
          failure is PdfCancelled
              ? const ImagesEditing(gaveUp: true)
              : ImagesEditing(failure: failure as PdfFailure),
        );
    }
  }

  void cancelAdding() {
    if (_state is ImagesAdding) _pickCancellation?.cancel();
  }

  /// Uma imagem por vez: a recusa de uma não afeta as outras.
  Future<void> _read(List<PickedFile> files) async {
    // Desistir não apaga as recusas nem o nome.
    if (files.isEmpty) return _set(const ImagesEditing(gaveUp: true));
    _refusals.clear();
    _keepName = false;
    final reading = _reading = Object();
    final added = [
      for (final file in files) ImageItem(id: _nextId++, file: file),
    ];
    _items.addAll(added);
    _set(const ImagesAdding());
    _slow = Timer(progressDelay, () => _set(const ImagesAdding(slow: true)));

    for (final item in added) {
      // Tirada da lista enquanto esperava.
      if (_find(item.id) == null) continue;
      final result = await _builder.inspect(item.file);
      if (_disposed) return;
      final size = result is Ok<PdfImage>
          ? await _sizeOf(item.file.path)
          : null;
      if (_disposed) return;
      final index = _items.indexWhere((other) => other.id == item.id);
      if (index < 0) continue;
      switch (result) {
        case Ok(:final value):
          _items[index] = _items[index].copyWith(
            image: value,
            sizeInBytes: size,
          );
        case Err(:final failure):
          _items.removeAt(index);
          _refusals.add((name: item.name, failure: failure as PdfFailure));
          unawaited(_picker.discard([item.file]));
      }
      notifyListeners();
    }
    // A lista foi esvaziada no meio, e a tela já seguiu.
    if (_reading != reading) return;
    _reading = null;
    _stopSlow();
    _set(const ImagesEditing());
  }

  ImageItem? _find(int id) {
    for (final item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }

  /// A lista só muda fora da geração.
  bool get _canEdit => _state is ImagesEditing || _state is ImagesAdding;

  /// Leva a imagem da posição [from] para a posição [to].
  /// Se a ordem mudou.
  bool move(int from, int to) {
    if (_disposed || !_canEdit || from == to) return false;
    if (to < 0 || to >= _items.length) return false;
    _items.insert(to, _items.removeAt(from));
    _listChanged();
    return true;
  }

  /// Se a imagem saiu.
  bool remove(int id) {
    final item = _find(id);
    if (_disposed || !_canEdit || item == null) return false;
    _items.remove(item);
    thumbnails.forget(id);
    unawaited(_picker.discard([item.file]));
    // Sem imagem na lista, a leitura acabou: os botões de escolher voltam.
    if (_items.isEmpty && _reading != null) {
      _reading = null;
      _stopSlow();
      _state = const ImagesEditing(gaveUp: true);
    }
    _listChanged();
    return true;
  }

  void setPageSize(ImagePageSize size) {
    if (_disposed || !_canEdit || size == _pageSize) return;
    _pageSize = size;
    _listChanged();
  }

  /// Uma falha anterior não vale para o PDF novo.
  void _listChanged() {
    _keepName = false;
    if (_state is ImagesEditing) _state = const ImagesEditing();
    notifyListeners();
  }

  void dismissRefusals() {
    if (_refusals.isEmpty) return;
    _refusals.clear();
    notifyListeners();
  }

  Future<void> generate() async {
    if (_disposed || _state is! ImagesEditing || !canGenerate) return;
    if (!_keepName) _name = _suggestedName(_now());
    await (_generation = _generate());
  }

  static String _suggestedName(DateTime date) {
    String two(int value) => value.toString().padLeft(2, '0');
    return 'imagens-${two(date.day)}-${two(date.month)}-${date.year}';
  }

  void cancelGeneration() {
    final state = _state;
    if (state is! ImagesRunning || state.cancelling) return;
    _cancellation?.cancel();
    _set(
      ImagesRunning(
        visible: state.visible,
        progress: state.progress,
        cancelling: true,
      ),
    );
  }

  /// Gera o PDF. Com [thenShare], abre a folha em seguida.
  Future<void> _generate({bool thenShare = false}) async {
    final pages = [
      for (final item in _items) ImagePageLayout.of(item.image!, _pageSize),
    ];
    final cancellation = _cancellation = PdfCancellation();
    _expiresAt = null;
    _set(const ImagesRunning());
    _slow = Timer(progressDelay, () {
      final state = _state;
      if (state is! ImagesRunning) return;
      _set(
        ImagesRunning(
          visible: true,
          progress: state.progress,
          cancelling: state.cancelling,
        ),
      );
    });

    final result = await _builder.build(
      pages,
      name: _name,
      cancellation: cancellation,
      onProgress: (progress) {
        final state = _state;
        if (state is! ImagesRunning || state.cancelling) return;
        _set(ImagesRunning(visible: state.visible, progress: progress));
      },
    );
    _stopSlow();

    switch (result) {
      case Ok(:final value):
        if (_disposed) return _files.discard(value.path);
        _set(ImagesReady(output: value, pageCount: pages.length));
        unawaited(_readSize(value));
        if (thenShare) unawaited(share());
      case Err(:final failure):
        _set(
          failure is PdfCancelled
              ? const ImagesEditing()
              : ImagesEditing(
                  failure: failure as PdfFailure,
                  whileGenerating: true,
                ),
        );
    }
  }

  /// Sem o tamanho, a tela mostra só as páginas.
  Future<void> _readSize(PdfOutput output) async {
    final size = await _sizeOf(output.path);
    final state = _state;
    if (state is! ImagesReady || state.output != output || size == null) return;
    _set(state.copyWith(sizeInBytes: size, shareFailure: state.shareFailure));
  }

  void rename(String name) {
    if (name == _name) return;
    _name = name;
    notifyListeners();
  }

  Future<void> share() async {
    final ready = _state;
    if (_disposed ||
        ready is! ImagesReady ||
        ready.share != ImagesShare.idle ||
        _name.trim().isEmpty) {
      return;
    }
    final path = ready.output.path;
    if (_expiresAt case final expiresAt?) {
      // O prazo passou e o arquivo já pode ter saído: gera de novo.
      if (!_now().isBefore(expiresAt)) {
        _keepName = true;
        return _generation = _generate(thenShare: true);
      }
      // Ainda existe: renova o prazo para não sair com a folha aberta.
      _keep(path);
    }
    _set(ready.copyWith(share: ImagesShare.sharing));

    Result<ShareOutcome>? shared;
    try {
      shared = await _sharer.share([
        SharedFile(
          path: path,
          mimeType: 'application/pdf',
          name: pdfFileName(_name),
        ),
      ]);
    } finally {
      final current = _state;
      final state = current is ImagesReady ? current : ready;
      switch (shared) {
        case Ok(value: ShareOutcome.completed):
          _keep(path);
          _set(state.copyWith(share: ImagesShare.done));
          if (!_disposed) {
            _done = Timer(AppMotion.doneHold, () {
              final state = _state;
              if (state is ImagesReady) {
                _set(state.copyWith(share: ImagesShare.idle));
              }
            });
          }
        case Ok(value: ShareOutcome.cancelled):
          _set(state.copyWith(share: ImagesShare.idle));
          // O arquivo fica para outra tentativa; sem a tela, sai agora.
          if (_disposed) await _files.discard(path);
        case Err(:final failure):
          _set(
            state.copyWith(
              share: ImagesShare.idle,
              shareFailure: failure as FileShareFailure,
            ),
          );
          if (_disposed) await _files.discard(path);
        case null:
          _set(
            state.copyWith(
              share: ImagesShare.idle,
              shareFailure: const SharingUnavailable(),
            ),
          );
          if (_disposed) await _files.discard(path);
      }
    }
  }

  void _keep(String path) {
    _files.discardLater(path);
    _expiresAt = _now().add(_sharedFileGrace);
  }

  /// Volta da tela "Pronto": o arquivo criado sai, e a lista fica.
  void backToList() {
    final state = _state;
    if (state is! ImagesReady || state.share == ImagesShare.sharing) return;
    _done?.cancel();
    unawaited(_files.discard(state.output.path));
    _expiresAt = null;
    _keepName = false;
    _set(const ImagesEditing());
  }

  void _stopSlow() {
    _slow?.cancel();
    _slow = null;
  }

  void _set(ImagesState state) {
    if (_disposed) return;
    _state = state;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _stopSlow();
    _done?.cancel();
    _pickCancellation?.cancel();
    _cancellation?.cancel();
    // Com a folha aberta, o arquivo está em uso: quem cuida é [share].
    if (_state case ImagesReady(:final output, :final share)
        when share != ImagesShare.sharing) {
      unawaited(_files.discard(output.path));
    }
    thumbnails.dispose();
    final copies = [for (final item in _items) item.file];
    if (copies.isNotEmpty) {
      unawaited(_generation.whenComplete(() => _picker.discard(copies)));
    }
    super.dispose();
  }
}
