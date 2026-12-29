import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/qr_generator/domain/qr_style.dart';
import 'package:app/features/qr_generator/presentation/preview/appearance_actions.dart';
import 'package:app/features/qr_generator/presentation/style/qr_style_screen.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

/// O que o Flutter manda ao sistema em uma atualização: os filhos de cada nó.
typedef _Update = Map<int, ({List<int> traversal, List<int> hitTest})>;

final _updates = <_Update>[];

class _Binding extends AutomatedTestWidgetsFlutterBinding {
  @override
  ui.SemanticsUpdateBuilder createSemanticsUpdateBuilder() => _Recorder();
}

class _Recorder extends Fake implements ui.SemanticsUpdateBuilder {
  final _update = <int, ({List<int> traversal, List<int> hitTest})>{};

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName != #updateNode) {
      return super.noSuchMethod(invocation);
    }
    final args = invocation.namedArguments;
    _update[args[#id] as int] = (
      traversal: List.of(args[#childrenInTraversalOrder] as Int32List),
      hitTest: List.of(args[#childrenInHitTestOrder] as Int32List),
    );
    return null;
  }

  @override
  void updateCustomAction({
    required int id,
    String? label,
    String? hint,
    int overrideId = -1,
  }) {}

  @override
  ui.SemanticsUpdate build() {
    _updates.add(_update);
    return ui.SemanticsUpdateBuilder().build();
  }
}

void main() {
  _Binding();

  // O motor do iOS guarda só os nós alcançáveis a partir da raiz. Um filho
  // citado sem estar guardado nem vir na atualização vira um nó vazio de id 0,
  // que apaga a raiz e deixa o VoiceOver sem nada para ler.
  testWidgets('nenhuma atualização cita um nó que o sistema não tem', (
    tester,
  ) async {
    _updates.clear();
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: const [Locale('pt', 'BR')],
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push<QrStyle>(
              MaterialPageRoute(
                builder: (_) => QrStyleScreen(
                  target: QrStyleTarget.code,
                  style: const QrStyle(),
                  encoder: FakeQrEncoder(),
                  picker: FakeLogoPicker(),
                ),
              ),
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(Slider).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Slider).last);
    await tester.pumpAndSettle();

    final nodes = <int, List<int>>{};
    for (final update in _updates) {
      final known = {...nodes.keys, ...update.keys};
      for (final MapEntry(key: id, value: children) in update.entries) {
        expect(
          {...children.traversal, ...children.hitTest}.difference(known),
          isEmpty,
          reason: 'filhos do nó $id',
        );
        nodes[id] = children.traversal;
      }
      final reachable = <int>{};
      void visit(int id) {
        if (reachable.add(id)) nodes[id]?.forEach(visit);
      }

      visit(0);
      nodes.removeWhere((id, _) => !reachable.contains(id));
    }
    semantics.dispose();
  });
}
