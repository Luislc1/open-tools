// O que só o aparelho mostra: o plugin e a ponte registrados, a pasta
// temporária real e os atalhos de `/var`. A escolha em si depende de toque e não é automatizada.
import 'dart:io';

import 'package:app/core/result.dart';
import 'package:app/features/pdf_tools/data/files/pdf_temporary_files.dart';
import 'package:app/features/pdf_tools/data/picker/system_pdf_file_picker.dart';
import 'package:app/features/pdf_tools/domain/pdf_file_picker.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a pasta temporária é a do app, fora do que vai no backup', (
    tester,
  ) async {
    final support = await getApplicationSupportDirectory();
    // <contêiner>/Library/Application Support ao lado de <contêiner>/tmp.
    final container = support.parent.parent.resolveSymbolicLinksSync();

    expect(Directory.systemTemp.resolveSymbolicLinksSync(), '$container/tmp');
  });

  testWidgets('copia, descarta e limpa na pasta real', (tester) async {
    final temporary = Directory.systemTemp;
    final inbox = await Directory('${temporary.path}/com.exemplo.teste-Inbox')
        .create();
    final chosen = File('${inbox.path}/ficticio.pdf')
      ..writeAsBytesSync([1, 2, 3]);
    final picker = SystemPdfFilePicker(
      files: PdfTemporaryFiles(),
      openDocuments: ({acceptedTypeGroups = const []}) async => [
        // Como o iOS pode entregar: pelo caminho com o atalho resolvido.
        XFile(chosen.resolveSymbolicLinksSync()),
      ],
    );

    final result = await picker.pickPdfs();

    final file = (result as Ok<List<PickedFile>>).value.single;
    expect(File(file.path).readAsBytesSync(), [1, 2, 3]);
    expect(chosen.existsSync(), isFalse, reason: 'a cópia do iOS é movida');

    await picker.discard([file]);
    expect(File(file.path).existsSync(), isFalse);

    chosen.writeAsBytesSync([1]);
    await picker.cleanUp();
    expect(inbox.existsSync(), isFalse);
  });

  // O seletor do iOS fica aberto na tela até o fim dos testes, e o segundo
  // pedido pode nem chegar a ser apresentado por cima dele. O que se confere é
  // que o pedido chega ao iOS: sem o plugin ou a ponte, viria uma falha antes
  // do cancelamento.
  for (final (label, pick) in [
    (
      'documentos',
      (SystemPdfFilePicker picker, PdfCancellation cancellation) =>
          picker.pickPdfs(cancellation: cancellation),
    ),
    (
      'galeria',
      (SystemPdfFilePicker picker, PdfCancellation cancellation) =>
          picker.pickImages(ImageOrigin.gallery, cancellation: cancellation),
    ),
  ]) {
    testWidgets('o pedido de $label chega ao iOS e pode ser cancelado', (
      tester,
    ) async {
      final picker = SystemPdfFilePicker(files: PdfTemporaryFiles());
      final cancellation = PdfCancellation();
      var answered = false;

      final result = pick(picker, cancellation)
        ..whenComplete(() => answered = true);
      await Future<void>.delayed(const Duration(seconds: 3));
      expect(answered, isFalse, reason: 'o seletor deveria estar esperando');

      cancellation.cancel();
      expect(
        await result,
        isA<Err<List<PickedFile>>>().having(
          (err) => err.failure,
          'failure',
          isA<PdfCancelled>(),
        ),
      );
    });
  }
}
