import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/qr_generator/domain/qr_encoder.dart';
import 'package:app/features/qr_generator/domain/qr_matrix.dart';
import 'package:app/features/qr_generator/domain/qr_style.dart';
import 'package:app/features/qr_generator/presentation/form/qr_form_screen.dart';
import 'package:app/features/qr_generator/presentation/form/qr_form_values.dart';
import 'package:app/features/qr_generator/presentation/form/qr_form_view_model.dart';
import 'package:app/features/qr_generator/presentation/preview/appearance_actions.dart';
import 'package:app/features/qr_generator/presentation/preview/qr_preview.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/shared/widgets/labeled_field.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:app/shared/widgets/choice_group.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';
import '../support/results.dart';

final blueStyle = QrStyle(codeColor: ok(QrColor.fromHex('#1A3FD4')));

Future<void> pumpForm(
  WidgetTester tester,
  QrEncoder encoder, {
  QrFormValues values = const QrFormValues(),
  Brightness brightness = Brightness.light,
  FakeQrAppearanceCheck? check,
  bool logoMissing = false,
  Future<void> Function(QrFormResult)? onExport,
  Future<QrStyle?> Function(QrStyleTarget, QrStyle, QrFormResult?)? onCustomize,
}) {
  return tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(brightness),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: const [Locale('pt', 'BR')],
      locale: const Locale('pt', 'BR'),
      home: QrFormScreen(
        encoder: encoder,
        check: check ?? FakeQrAppearanceCheck(),
        initialValues: values,
        logoMissing: logoMissing,
        onExport: onExport ?? (_) async {},
        onCustomize: onCustomize ?? (_, _, _) async => null,
      ),
    ),
  );
}

Finder _input(String label) => find.descendant(
  of: find.byWidgetPredicate((w) => w is LabeledField && w.label == label),
  matching: find.byType(TextField),
);

TextField field(WidgetTester tester, String label) =>
    tester.widget<TextField>(_input(label));

Future<void> enter(WidgetTester tester, String label, String text) async {
  await tester.ensureVisible(_input(label));
  await tester.enterText(_input(label), text);
}

Future<void> selectTab(WidgetTester tester, String label) async {
  final tab = find.descendant(
    of: find.byType(ChoiceGroup),
    matching: find.text(label),
  );
  await tester.ensureVisible(tab);
  await tester.pumpAndSettle();
  await tester.tap(tab);
  await tester.pumpAndSettle();
}

PrimaryButton exportButton(WidgetTester tester) =>
    tester.widget<PrimaryButton>(find.byType(PrimaryButton));

QrMatrix? previewMatrix(WidgetTester tester) =>
    tester.widget<QrPreview>(find.byType(QrPreview)).matrix;
