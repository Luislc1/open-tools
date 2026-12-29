import 'package:package_info_plus/package_info_plus.dart';

/// A versão instalada, ou `null` se o aparelho não a informar.
Future<String?> appVersion() async {
  try {
    return (await PackageInfo.fromPlatform()).version;
  } catch (_) {
    return null;
  }
}
