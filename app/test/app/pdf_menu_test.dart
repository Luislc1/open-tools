import 'package:app/app/module_registry.dart';
import 'package:app/core/database/app_database.dart';
import 'package:app/core/failure.dart';
import 'package:app/core/module/tool_module.dart';
import 'package:app/core/result.dart';
import 'package:app/core/storage/private_folder.dart';
import 'package:app/shared/theme/tokens.dart';
import 'package:app/shared/widgets/line_icon.dart';
import 'package:app/shared/widgets/plate.dart';
import 'package:app/shared/widgets/tool_header.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/pump_app.dart';

class _NoFolder implements PrivateFolder {
  @override
  Future<Result<String>> path() async => const Err(StorageFailure());
}

/// Os módulos de verdade, sem tocar em plugin: só o menu e a tela vazia.
List<ToolModule> _modules() => registeredModules(
  AppDatabase(
    factory: databaseFactoryFfi,
    path: () async => const Err(StorageFailure()),
    migrations: () => const [],
  ),
  _NoFolder(),
);

const _titles = {
  'Unir': 'Unir PDFs',
  'Dividir': 'Dividir PDF',
  'Organizar': 'Organizar páginas',
  'Imagens': 'Imagens para PDF',
};

/// O nome na placa: "Imagens" também está em "Em breve".
Finder _name(String label) =>
    find.descendant(of: find.byType(Plate), matching: find.text(label));

Finder _shortcut(String label) =>
    find.ancestor(of: _name(label), matching: find.byType(Material)).first;

/// O `Color` com que a placa em volta de [finder] é pintada.
Color _plateOf(WidgetTester tester, Finder finder) => tester
    .element(find.ancestor(of: finder, matching: find.byType(Plate)).first)
    .findAncestorWidgetOfExactType<Theme>()!
    .data
    .extension<AppColors>()!
    .plate;

/// Quantos atalhos do PDF há na primeira linha.
Future<int> _columns(WidgetTester tester) async {
  await tester.ensureVisible(_name('Imagens'));
  await tester.pumpAndSettle();
  final tops = [
    for (final label in _titles.keys) tester.getTopLeft(_shortcut(label)).dy,
  ];
  return tops.where((top) => top == tops.first).length;
}

void main() {
  setUpAll(loadAppFont);

  for (final brightness in Brightness.values) {
    testWidgets('cada placa tem a sua cor ($brightness)', (tester) async {
      useScreen(tester, brightness: brightness);
      await pumpApp(tester, modules: _modules());
      final colors = brightness == Brightness.light
          ? AppColors.light
          : AppColors.dark;

      expect(_plateOf(tester, find.text('Wi-Fi')), colors.plate);
      expect(_plateOf(tester, find.text('Unir')), colors.pdfPlate);
    });
  }

  testWidgets('os atalhos levam o título de cada função', (tester) async {
    final semantics = tester.ensureSemantics();
    useScreen(tester);
    await pumpApp(tester, modules: _modules());

    for (final MapEntry(key: label, value: title) in _titles.entries) {
      expect(
        tester.getSemantics(_name(label)),
        isSemantics(label: title, isButton: true, hasTapAction: true),
      );
    }
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantics.dispose();
  });

  testWidgets('a placa vira no cabeçalho verde, com o título', (tester) async {
    useScreen(tester);
    await pumpApp(tester, modules: _modules());

    for (final MapEntry(key: label, value: title) in _titles.entries) {
      await tester.ensureVisible(_name(label));
      await tester.pumpAndSettle();
      await tester.tap(_name(label));
      await tester.pump();
      // Depois da metade da virada, o que se vê é o verso.
      await tester.pump(const Duration(milliseconds: 300));
      final back = find.descendant(
        of: find.byKey(const ValueKey('plate-flip')),
        matching: find.text(title),
      );
      expect(back, findsOneWidget, reason: title);
      expect(tester.element(back).colors.plate, AppColors.light.pdfPlate);

      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(ToolHeader),
          matching: find.text(title),
        ),
        findsOneWidget,
      );
      await tester.tap(find.bySemanticsLabel('Voltar'));
      await tester.pumpAndSettle();
    }
  });

  // As larguras de docs/design/identidade.md, "Fonte ampliada".
  for (final (width, scale, columns) in [
    (375.0, 1.0, 2),
    (390.0, 1.0, 2),
    (440.0, 1.0, 4),
    (320.0, 1.3, 2),
    (320.0, 2.0, 1),
  ]) {
    testWidgets('$width pontos a ${scale}x: $columns por linha', (
      tester,
    ) async {
      useScreen(tester, size: Size(width, 844), textScale: scale);
      await pumpApp(tester, modules: _modules());

      expect(await _columns(tester), columns);
      // Sozinho na linha, o ícone vai à esquerda do nome; senão, em cima.
      for (final label in _titles.keys) {
        final icon = tester.getRect(
          find.descendant(
            of: _shortcut(label),
            matching: find.byType(LineIcon),
          ),
        );
        final name = tester.getRect(_name(label));
        if (columns == 1) {
          expect(icon.right, lessThan(name.left), reason: label);
        } else {
          expect(icon.bottom, lessThan(name.top), reason: label);
        }
      }
      // Nenhum nome parte no meio.
      for (final label in _titles.keys) {
        final paragraph = tester.renderObject<RenderParagraph>(_name(label));
        expect(
          paragraph
              .getBoxesForSelection(
                TextSelection(baseOffset: 0, extentOffset: label.length),
              )
              .map((box) => box.top.round())
              .toSet(),
          hasLength(1),
          reason: label,
        );
      }
      expect(tester.takeException(), isNull);
    });
  }
}
