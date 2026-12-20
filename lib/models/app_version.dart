import 'dart:convert';

/// Número de uma versão do app, `x.y.z`.
class AppVersion implements Comparable<AppVersion> {
  const AppVersion(this.major, this.minor, this.patch);

  final int major;
  final int minor;
  final int patch;

  static final _format = RegExp(r'^(\d{1,6})\.(\d{1,6})\.(\d{1,6})(\+\d+)?$');

  /// `null` se [text] não for `x.y.z`. O `+build` é ignorado.
  static AppVersion? tryParse(String text) {
    final match = _format.firstMatch(text);
    if (match == null) return null;
    return AppVersion(
      int.parse(match[1]!),
      int.parse(match[2]!),
      int.parse(match[3]!),
    );
  }

  bool operator >(AppVersion other) => compareTo(other) > 0;

  @override
  int compareTo(AppVersion other) {
    final byMajor = major.compareTo(other.major);
    if (byMajor != 0) return byMajor;
    final byMinor = minor.compareTo(other.minor);
    return byMinor != 0 ? byMinor : patch.compareTo(other.patch);
  }

  @override
  bool operator ==(Object other) =>
      other is AppVersion && compareTo(other) == 0;

  @override
  int get hashCode => Object.hash(major, minor, patch);

  @override
  String toString() => '$major.$minor.$patch';
}

/// Versão publicada no site do Vet Plus.
///
/// Contrato: `specs/010-site-and-app-update/contracts/version-json.md`.
class PublishedVersion {
  const PublishedVersion({
    required this.version,
    required this.notes,
    required this.minAndroidSdk,
    required this.apkUrl,
    required this.size,
    required this.sha256,
  });

  final AppVersion version;

  /// O que mudou, um item por linha.
  final List<String> notes;
  final int minAndroidSdk;
  final Uri apkUrl;

  /// Tamanho do instalador, em bytes.
  final int size;

  /// SHA-256 do instalador, em hexadecimal minúsculo.
  final String sha256;

  static const _schema = 1;
  static const _maxSize = 200 * 1024 * 1024;
  static const _officialPath =
      '/Noobs-Corp-Labs/Vet_Plus_Mobile/releases/download/';
  static final _sha256Format = RegExp(r'^[0-9a-fA-F]{64}$');

  /// Lê o `version.json`; `null` se ele não seguir o contrato.
  ///
  /// [officialOnly] recusa instaladores fora das releases do Vet Plus. Só os
  /// testes, com um servidor próprio, passam `false`.
  static PublishedVersion? tryParse(String text, {bool officialOnly = true}) {
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      return null;
    }
    if (json case {
      'schema': _schema,
      'version': final String versionText,
      'notes': final List<Object?> notes,
      'min_android_sdk': final int minAndroidSdk,
      'apk': {
        'url': final String urlText,
        'size': final int size,
        'sha256': final String sha256,
      },
    }) {
      final version = AppVersion.tryParse(versionText);
      final url = Uri.tryParse(urlText);
      if (version == null ||
          url == null ||
          (officialOnly && !_isOfficial(url)) ||
          size <= 0 ||
          size > _maxSize ||
          !_sha256Format.hasMatch(sha256)) {
        return null;
      }
      return PublishedVersion(
        version: version,
        notes: List.unmodifiable(notes.whereType<String>()),
        minAndroidSdk: minAndroidSdk,
        apkUrl: url,
        size: size,
        sha256: sha256.toLowerCase(),
      );
    }
    return null;
  }

  static bool _isOfficial(Uri url) =>
      url.isScheme('https') &&
      url.host == 'github.com' &&
      url.port == 443 &&
      url.userInfo.isEmpty &&
      url.path.startsWith(_officialPath);
}
