import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

import '../../../../core/result.dart';
import '../../domain/page_processor.dart';

/// Transforma a prévia em imagem. Trocado nos testes.
typedef PhotoDecoder = Future<ui.Image?> Function(Uint8List bytes);

/// Decodifica fora do `imageCache`: a foto do documento só existe enquanto a
/// tela existir. Sem valor, os bytes não são uma imagem.
Future<ui.Image?> decodePhoto(Uint8List bytes) async {
  try {
    final codec = await ui.instantiateImageCodec(bytes);
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  } on Exception {
    return null;
  }
}

/// A foto inteira, no fundo da tela de cantos.
sealed class CropPhoto {
  const CropPhoto();
}

final class CropLoading extends CropPhoto {
  const CropLoading();
}

final class CropReady extends CropPhoto {
  const CropReady(this.image);

  /// É da [CropViewModel], que a descarta.
  final ui.Image image;
}

final class CropFailed extends CropPhoto {
  const CropFailed(this.failure);

  final ScanFailure failure;
}

/// Os cantos de uma página enquanto a pessoa os ajusta. A página só muda
/// quando a tela devolve [result].
class CropViewModel extends ChangeNotifier {
  CropViewModel({
    required this._processor,
    required this.page,
    this._decode = decodePhoto,
  }) : _points = page.corners.points;

  /// Quanto cada ação do VoiceOver move um canto, em fração da foto.
  static const step = 0.01;

  final PageProcessor _processor;
  final PhotoDecoder _decode;
  final ScanPage page;

  List<ScanPoint> _points;
  CropPhoto _photo = const CropLoading();
  ScanCancellation? _loading;
  bool _disposed = false;

  CropPhoto get photo => _photo;

  /// Os cantos da tela, na ordem de [ScanCorner]. Podem não formar um recorte.
  List<ScanPoint> get points => List.unmodifiable(_points);

  ScanPoint operator [](ScanCorner corner) => _points[corner.index];

  Result<ScanCorners> get _validated => ScanCorners.validate(
    topLeft: _points[0],
    topRight: _points[1],
    bottomRight: _points[2],
    bottomLeft: _points[3],
  );

  /// Por que os cantos da tela são recusados, se forem.
  CornerProblem? get problem => switch (_validated) {
    Err(failure: InvalidCorners(:final problem)) => problem,
    _ => null,
  };

  bool get canReset => !listEquals(_points, page.automaticCorners.points);

  /// A página com o recorte da tela, ou `null` se ele não vale ou se a foto
  /// não abriu.
  ScanPage? get result => switch ((_photo, _validated)) {
    (CropReady(), Ok(:final value)) => page.copyWith(corners: value),
    _ => null,
  };

  /// Pede a foto inteira, sem recorte, giro nem filtro.
  Future<void> load() async {
    if (_disposed || _loading != null || _photo is CropReady) return;
    final cancellation = _loading = ScanCancellation();
    _photo = const CropLoading();
    notifyListeners();
    final preview = await _processor.preview(
      page.copyWith(
        corners: ScanCorners.full,
        quarterTurns: 0,
        filter: ScanFilter.original,
      ),
      maxSide: PageProcessor.maxPreviewSide,
      cancellation: cancellation,
    );
    if (_disposed) return;
    final CropPhoto next;
    switch (preview) {
      case Ok(:final value):
        final image = await _decode(value);
        if (_disposed) {
          image?.dispose();
          return;
        }
        next = image == null
            ? const CropFailed(ScanImageRejected(ScanImageProblem.unreadable))
            : CropReady(image);
      case Err(:final failure):
        next = CropFailed(
          failure is ScanFailure ? failure : const ScanOperationFailed(),
        );
    }
    _loading = null;
    _photo = next;
    notifyListeners();
  }

  /// Leva um canto a [to], sem sair da foto.
  void moveCorner(ScanCorner corner, ScanPoint to) {
    final next = _inside(to);
    if (next == _points[corner.index]) return;
    _points = [..._points]..[corner.index] = next;
    notifyListeners();
  }

  /// Onde o canto ficaria depois de andar [dx] e [dy].
  ScanPoint nudged(ScanCorner corner, double dx, double dy) {
    final from = _points[corner.index];
    return _inside(ScanPoint(from.x + dx, from.y + dy));
  }

  void reset() {
    if (!canReset) return;
    _points = page.automaticCorners.points;
    notifyListeners();
  }

  /// Arredonda para a soma dos passos não deixar resto.
  static ScanPoint _inside(ScanPoint point) {
    double clamp(double value) =>
        (value.clamp(0.0, 1.0) * 1e6).roundToDouble() / 1e6;
    return ScanPoint(clamp(point.x), clamp(point.y));
  }

  @override
  void dispose() {
    _disposed = true;
    _loading?.cancel();
    if (_photo case CropReady(:final image)) image.dispose();
    super.dispose();
  }
}
