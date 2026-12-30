// O que a ponte do seletor de fotos aceita e recusa antes de abrir o seletor.
// Só o aparelho mostra isso: a conferência é feita no Swift.
import 'dart:async';
import 'dart:io';

import 'package:app/core/files/temporary_files.dart';
import 'package:app/core/photos/photos.g.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Matcher refused = throwsA(
    isA<PlatformException>()
        .having((e) => e.code, 'code', 'failed')
        .having((e) => e.message, 'message', isNull)
        .having((e) => e.details, 'details', isNull),
  );

  testWidgets('só grava numa pasta dentro da temporária do app', (
    tester,
  ) async {
    final temporary = Directory.systemTemp;
    final api = PhotoPickerApi();
    final scanner = TemporaryFiles('doc_scanner', prefix: 'scan_');
    final folder = File(await scanner.newFilePath('')).parent.path;
    // Um atalho dentro da temporária que aponta para fora dela.
    final link = await Link('${temporary.path}/atalho_ficticio')
        .create(temporary.parent.path);
    addTearDown(link.delete);

    for (final outside in [
      temporary.path,
      temporary.parent.path,
      '$folder/../..',
      link.path,
      '${temporary.path}/nao_existe',
      'relativa',
    ]) {
      await expectLater(api.pickPhotos(outside, 'scan_'), refused);
    }
    for (final prefix in ['', '../', 'a/b_', 'semfim']) {
      await expectLater(api.pickPhotos(folder, prefix), refused);
    }
  });

  // A conferência só é exposta por `pickPhotos`, então o primeiro pedido aceito
  // abre o seletor, sem ninguém tocar nele, e fica sem resposta. Os seguintes
  // respondem `busy`, que o Swift só devolve depois de aceitar pasta e prefixo.
  // Fica por último: o seletor continua aberto até o fim do arquivo.
  testWidgets('aceita a pasta do módulo, com e sem atalhos', (tester) async {
    final api = PhotoPickerApi();
    final scanner = TemporaryFiles('doc_scanner', prefix: 'scan_');
    final folder = File(await scanner.newFilePath('')).parent.path;
    final link = await Link(
      '${Directory.systemTemp.path}/atalho_interno_ficticio',
    ).create(folder);
    addTearDown(link.delete);

    Object? firstAnswer;
    unawaited(
      api
          .pickPhotos(folder, scanner.prefix)
          .then<void>(
            (paths) => firstAnswer = paths,
            onError: (Object error) => firstAnswer = error,
          ),
    );
    await Future<void>.delayed(const Duration(seconds: 3));
    expect(firstAnswer, isNull, reason: 'o seletor deveria estar esperando');

    final resolved = Directory(folder).resolveSymbolicLinksSync();
    // No iPhone, `/var` aponta para `/private/var`. No simulador não há esse
    // atalho, e as duas formas ficam iguais.
    final short = resolved.replaceFirst(RegExp('^/private/'), '/');
    for (final accepted in {folder, resolved, short, link.path}) {
      await expectLater(
        api.pickPhotos(accepted, 'pdf_'),
        throwsA(isA<PlatformException>().having((e) => e.code, 'code', 'busy')),
        reason: accepted,
      );
    }
    await api.cancelPickPhotos();
  });
}
