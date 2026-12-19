import 'package:package_info_plus/package_info_plus.dart';

/// Versão do app (sem o build) a partir do pubspec — fonte única.
Future<String> appVersion() async {
  final info = await PackageInfo.fromPlatform();
  return info.version;
}
