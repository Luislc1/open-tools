import 'package:app/app/settings/app_version.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Na mesma ordem: o pacote guarda a resposta depois que ela existe.
  test('sem resposta do aparelho não há versão, e com ela há', () async {
    expect(await appVersion(), isNull);

    PackageInfo.setMockInitialValues(
      appName: 'Open Tool',
      packageName: 'com.luis.opentool',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
    expect(await appVersion(), '1.0.0');
  });
}
