import 'dart:async';

import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/result.dart';
import 'package:app/core/sharing/exported_files.dart';
import 'package:app/core/sharing/file_sharer.dart';
import 'package:app/features/doc_scanner/domain/page_processor.dart';
import 'package:app/features/doc_scanner/presentation/review/review_screen.dart';
import 'package:app/features/doc_scanner/presentation/review/review_view_model.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';

class FakeSharer implements FileSharer {
  Result<ShareOutcome> result = const Ok(ShareOutcome.completed);
  Completer<void>? gate;
  final shared = <SharedFile>[];

  @override
  Future<Result<ShareOutcome>> share(List<SharedFile> files) async {
    shared.addAll(files);
    await gate?.future;
    return result;
  }
}

class FakeFiles implements ExportedFiles {
  final discarded = <String>[];
  final later = <String>[];

  @override
  Future<void> discard(String path) async => discarded.add(path);

  @override
  void discardLater(String path) => later.add(path);
}

List<String> paths(int count, [String prefix = 'pagina']) => [
  for (var i = 1; i <= count; i++) '/temporario/$prefix-$i.jpg',
];

class ReviewFakes {
  ReviewFakes({int pages = 3}) {
    camera.paths = paths(pages);
  }

  final camera = FakeDocumentCamera();
  final processor = FakePageProcessor();
  final exporter = FakeScanExporter();
  final sharer = FakeSharer();
  final files = FakeFiles();
  DateTime clock = DateTime(2026, 12, 30, 23, 30);

  ScannerViewModel viewModel() => viewModelWith(processor: processor);

  ScannerViewModel viewModelWith({
    required PageProcessor processor,
    List<ScanInput>? initialPhotos,
  }) => ScannerViewModel(
    initialPhotos: initialPhotos,
    camera: camera,
    processor: processor,
    exporter: exporter,
    sharer: sharer,
    files: files,
    sizeOf: (_) async => 1200000,
    now: () => clock,
  );

  Widget screen({
    bool startWithCamera = true,
    bool startWithPhotos = false,
    List<ScanInput>? initialPhotos,
    AddScanPhotos? onAddPhotos,
    AdjustScanCorners? onAdjustCorners,
    VoidCallback? onOpenSettings,
  }) => ScannerReviewScreen(
    camera: camera,
    processor: processor,
    exporter: exporter,
    sharer: sharer,
    files: files,
    startWithCamera: startWithCamera,
    startWithPhotos: startWithPhotos,
    initialPhotos: initialPhotos,
    onAddPhotos: onAddPhotos,
    onAdjustCorners: onAdjustCorners,
    onOpenSettings: onOpenSettings,
    sizeOf: (_) async => 1200000,
    now: () => clock,
  );
}

Widget _app(Widget home, Brightness brightness) => MaterialApp(
  theme: buildAppTheme(brightness),
  localizationsDelegates: const [
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ],
  supportedLocales: const [Locale('pt', 'BR')],
  locale: const Locale('pt', 'BR'),
  home: home,
);

/// Abre a tela sem esperar assentar, para ver o andamento, que se anima.
Future<void> pumpThemedScreen(WidgetTester tester, Widget screen) async {
  await tester.pumpWidget(_app(screen, Brightness.light));
  await tester.pump();
}

/// Abre a tela por cima de um "menu", para Voltar ter para onde ir.
Future<void> pumpReview(
  WidgetTester tester,
  Widget screen, {
  Brightness brightness = Brightness.light,
}) async {
  await tester.pumpWidget(
    _app(
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () =>
                Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => screen)),
            child: const Text('menu'),
          ),
        ),
      ),
      brightness,
    ),
  );
  await tester.tap(find.text('menu'));
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text).last;
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> goBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}
