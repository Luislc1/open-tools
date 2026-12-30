import 'package:flutter/services.dart';

import '../scanner.g.dart';

/// Abre os Ajustes do iPhone na página do app.
Future<void> openAppSettings({AppSettingsApi? api}) async {
  try {
    await (api ?? AppSettingsApi()).open();
  } on PlatformException {
    // Não há outra saída: a tela continua com os passos para abrir à mão.
  }
}
