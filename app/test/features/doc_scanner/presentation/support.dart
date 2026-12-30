import 'dart:async';
import 'dart:ui' as ui;

import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/photos/photo_picker.dart';
import 'package:app/core/result.dart';
import 'package:app/features/doc_scanner/domain/page_processor.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

/// O seletor falso: [failure] e [gate] seguem os do processador.
class FakePhotoPicker implements PhotoPicker {
  List<PickedCopy> picked = copies(2);
  PickFailure? failure;
  Completer<void>? gate;
  PickProgressListener? progress;
  PickCancellation? cancellation;
  final sources = <PhotoSource>[];
  final discarded = <String>{};

  @override
  Future<Result<List<PickedCopy>>> pickImages(
    PhotoSource source, {
    PickProgressListener? onProgress,
    PickCancellation? cancellation,
  }) async {
    sources.add(source);
    progress = onProgress;
    this.cancellation = cancellation;
    await gate?.future;
    final failure = this.failure;
    return failure != null ? Err(failure) : Ok(List.of(picked));
  }

  @override
  Future<void> discard(List<String> paths) async => discarded.addAll(paths);
}

String photoPath(int number) => '/temporario/foto-$number.jpg';

List<PickedCopy> copies(int count) => [
  for (var i = 1; i <= count; i++)
    PickedCopy(path: photoPath(i), name: 'recibo da padaria $i.jpg'),
];

/// Cantos diferentes por foto e falha só na procura.
class PathPageProcessor extends FakePageProcessor {
  final found = <String, ScanCorners>{};
  final detectFailures = <String, ScanFailure>{};
  final previewCancellations = <ScanCancellation>[];

  @override
  Future<Result<Uint8List>> preview(
    ScanPage page, {
    required int maxSide,
    ScanCancellation? cancellation,
  }) {
    if (cancellation != null) previewCancellations.add(cancellation);
    return super.preview(page, maxSide: maxSide, cancellation: cancellation);
  }

  @override
  Future<Result<ScanCorners>> detectCorners(
    String path, {
    ScanCancellation? cancellation,
  }) async {
    final answer = await super.detectCorners(path, cancellation: cancellation);
    final failure = detectFailures[path];
    if (failure != null) return Err(failure);
    return switch (answer) {
      Ok() => Ok(found[path] ?? corners),
      Err() => answer,
    };
  }
}

/// Um recorte com a mesma folga nos quatro lados.
ScanCorners inset(double margin) => switch (ScanCorners.validate(
  topLeft: ScanPoint(margin, margin),
  topRight: ScanPoint(1 - margin, margin),
  bottomRight: ScanPoint(1 - margin, 1 - margin),
  bottomLeft: ScanPoint(margin, 1 - margin),
)) {
  Ok(:final value) => value,
  Err() => throw StateError('recorte inválido'),
};

/// Fotos feitas na hora, sem o decodificador do Flutter, que não responde no
/// relógio falso.
class FakeDecoder {
  final made = <ui.Image>[];
  bool broken = false;

  Future<ui.Image?> call(Uint8List bytes) async {
    if (broken) return null;
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawColor(const Color(0xFF5A4636), BlendMode.src);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(30, 40);
    picture.dispose();
    made.add(image);
    return image;
  }
}

/// O que a rota aberta devolveu.
class Returned<T> {
  bool closed = false;
  T? value;
}

/// Abre [screen] por cima de uma tela vazia, para o retorno ser conferido.
Future<Returned<T>> pumpRoute<T>(
  WidgetTester tester,
  Widget screen, {
  Brightness brightness = Brightness.light,
  bool settle = true,
}) async {
  final returned = Returned<T>();
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(brightness),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: const [Locale('pt', 'BR')],
      locale: const Locale('pt', 'BR'),
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            returned.value = await Navigator.of(context)
                .push<T>(MaterialPageRoute(builder: (_) => screen));
            returned.closed = true;
          },
          child: const Text('abrir'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }
  return returned;
}

/// O que o VoiceOver ouviu.
List<String> listenAnnouncements(WidgetTester tester) {
  final heard = <String>[];
  tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(
    SystemChannels.accessibility,
    (message) async {
      final map = message! as Map<Object?, Object?>;
      if (map['type'] == 'announce') {
        heard.add((map['data']! as Map)['message'] as String);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger
        .setMockDecodedMessageHandler<Object?>(
          SystemChannels.accessibility,
          null,
        ),
  );
  return heard;
}
