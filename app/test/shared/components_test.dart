import 'package:app/shared/theme/tokens.dart';
import 'package:app/shared/widgets/empty_state.dart';
import 'package:app/shared/widgets/labeled_field.dart';
import 'package:app/shared/widgets/list_row.dart';
import 'package:app/shared/widgets/notice.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:app/shared/widgets/tab_title.dart';
import 'package:app/shared/widgets/text_tabs.dart';
import 'package:app/shared/widgets/tool_header.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/pump_app.dart';

/// Todos os componentes juntos, como aparecem nas telas.
class _Gallery extends StatelessWidget {
  const _Gallery(this.controller);

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const ToolHeader(title: 'QR Code'),
        TabTitle(
          'Histórico',
          action: TextButton(
            onPressed: () {},
            child: const Text('Apagar tudo'),
          ),
        ),
        TextTabs(
          labels: const ['Wi-Fi', 'Link', 'Texto', 'Contato'],
          selected: 1,
          onSelected: (_) {},
        ),
        LabeledField(
          label: 'Endereço',
          labelWidth: AppSizes.shortFieldLabelWidth,
          controller: controller,
          errorText: 'O endereço tem um espaço.',
          trailing: TextButton(onPressed: () {}, child: const Text('Mostrar')),
        ),
        const Notice.good('Leitura conferida neste aparelho'),
        const Notice.neutral('Escreva o nome da rede.'),
        ListRow(label: 'Versão', value: '1.0.0', onTap: () {}, opens: true),
        const EmptyState(title: 'Nenhum código ainda', message: 'Nada aqui.'),
        PrimaryButton(label: 'Exportar', onPressed: () {}),
        const PrimaryButton(label: 'Exportar mais', onPressed: null),
      ],
    );
  }
}

void main() {
  setUpAll(loadAppFont);

  late TextEditingController controller;
  setUp(() => controller = TextEditingController(text: 'open tools.com'));
  tearDown(() => controller.dispose());

  for (final brightness in Brightness.values) {
    for (final width in [390.0, 320.0]) {
      for (final scale in [1.0, 1.3, 2.0]) {
        testWidgets(
          '${brightness.name}, fonte $scale, largura $width: sem estouro',
          (tester) async {
            useScreen(tester, size: Size(width, 2000), textScale: scale);
            await pumpThemed(
              tester,
              _Gallery(controller),
              brightness: brightness,
            );

            expect(tester.takeException(), isNull);
            await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
            await expectLater(
              tester,
              meetsGuideline(labeledTapTargetGuideline),
            );
          },
        );
      }
    }
  }

  testWidgets('ação principal ativa, desligada e em andamento', (tester) async {
    final handle = tester.ensureSemantics();
    var taps = 0;

    await pumpThemed(
      tester,
      PrimaryButton(label: 'Exportar', onPressed: () => taps++),
    );
    await tester.tap(find.text('Exportar'));
    expect(taps, 1);
    expect(
      tester.getSemantics(find.text('Exportar')),
      isSemantics(
        label: 'Exportar',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );

    await pumpThemed(
      tester,
      const PrimaryButton(label: 'Exportar', onPressed: null),
    );
    expect(
      tester.getSemantics(find.text('Exportar')),
      isSemantics(isButton: true, isEnabled: false, hasTapAction: false),
    );

    await pumpThemed(
      tester,
      PrimaryButton(
        label: 'Preparando o PNG',
        busy: true,
        onPressed: () => taps++,
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.text('Preparando o PNG'));
    expect(taps, 1);
    expect(tester.hasRunningAnimations, isTrue);
    expect(
      tester.getSemantics(find.text('Preparando o PNG')),
      isSemantics(isEnabled: false, isLiveRegion: true),
    );
    handle.dispose();
  });

  testWidgets('o progresso fica parado com Reduzir Movimento', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await pumpThemed(
      tester,
      const PrimaryButton(label: 'Preparando', busy: true, onPressed: null),
    );
    await tester.pumpAndSettle();

    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('campo: rótulo, erro e rótulo acima com fonte ampliada', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final field = LabeledField(
      label: 'Endereço',
      controller: controller,
      errorText: 'Tire o espaço.',
    );

    useScreen(tester);
    await pumpThemed(tester, field);
    expect(
      tester.getTopLeft(find.byType(TextField)).dx,
      greaterThanOrEqualTo(tester.getTopRight(find.text('Endereço')).dx),
    );
    expect(
      tester.getSemantics(find.byType(TextField)),
      isSemantics(label: 'Endereço', isTextField: true),
    );
    expect(find.text('Tire o espaço.'), findsOneWidget);
    expect(controller.text, 'open tools.com');

    useScreen(tester, textScale: 1.3);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.byType(TextField)).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(find.text('Endereço')).dy),
    );
    handle.dispose();
  });

  testWidgets('abas: tocam, marcam a atual e têm 44 de largura', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    var selected = -1;
    await pumpThemed(
      tester,
      TextTabs(
        labels: const ['Wi-Fi', 'Link'],
        selected: 0,
        onSelected: (index) => selected = index,
      ),
    );

    expect(
      tester.getSemantics(find.text('Wi-Fi')),
      isSemantics(label: 'Wi-Fi', isButton: true, isSelected: true),
    );
    expect(
      tester.getSemantics(find.text('Link')),
      isSemantics(isSelected: false),
    );
    await tester.tap(find.text('Link'));
    expect(selected, 1);
    handle.dispose();
  });

  testWidgets('cabeçalho: Voltar fecha a tela', (tester) async {
    final handle = tester.ensureSemantics();
    var backs = 0;
    await pumpThemed(
      tester,
      ToolHeader(title: 'QR Code', onBack: () => backs++),
    );

    expect(
      tester.getSemantics(find.bySemanticsLabel('Voltar')),
      isSemantics(label: 'Voltar', isButton: true, hasTapAction: true),
    );
    await tester.tap(find.bySemanticsLabel('Voltar'));
    expect(backs, 1);
    handle.dispose();
  });
}
