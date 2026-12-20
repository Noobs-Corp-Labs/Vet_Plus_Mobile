import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:vet_plus/models/app_version.dart';
import 'package:vet_plus/providers/app_update_controller.dart';
import 'package:vet_plus/services/app_dependencies.dart';
import 'package:vet_plus/services/app_update/app_update.dart';

Map<String, Object?> versionJson() => {
  'schema': 1,
  'version': '1.2.0',
  'published_at': '2026-12-20T14:00:00Z',
  'notes': ['Avisa quando existe uma versão nova.'],
  'min_android_sdk': 24,
  'apk': {
    'url':
        'https://github.com/Noobs-Corp-Labs/Vet_Plus_Mobile/releases/download/1.2.0/vet-plus-1.2.0.apk',
    'size': 57671680,
    'sha256': 'a' * 64,
  },
};

PublishedVersion publishedVersion(
  String version, {
  int minAndroidSdk = 24,
  List<String> notes = const ['Avisa quando existe uma versão nova.'],
}) => PublishedVersion(
  version: AppVersion.tryParse(version)!,
  notes: notes,
  minAndroidSdk: minAndroidSdk,
  apkUrl: Uri.parse('https://github.com/vet-plus.apk'),
  size: 57671680,
  sha256: 'a' * 64,
);

class FakeVersionSource implements PublishedVersionSource {
  PublishedVersion? published = publishedVersion('1.2.0');
  int calls = 0;

  /// Segura a resposta até ser completado.
  Completer<void>? gate;

  @override
  Future<PublishedVersion?> latest() async {
    calls++;
    await gate?.future;
    return published;
  }
}

class FakeDownloader implements UpdateDownloader {
  int downloads = 0;
  int discards = 0;
  late ValueChanged<double> onProgress;
  Completer<String> _result = Completer();

  @override
  Future<String> download(
    PublishedVersion version, {
    required ValueChanged<double> onProgress,
  }) {
    downloads++;
    this.onProgress = onProgress;
    return (_result = Completer()).future;
  }

  void finish() => _result.complete('/cache/vet-plus.apk');

  void fail(UpdateError error) =>
      _result.completeError(UpdateException(error));

  @override
  void cancel() {
    if (downloads > 0 && !_result.isCompleted) fail(UpdateError.cancelled);
  }

  @override
  Future<void> discard() async => discards++;
}

class FakeInstaller implements AppInstaller {
  bool allowed = true;

  /// O que a pessoa faz na configuração do Android.
  bool allows = true;
  int permissionRequests = 0;
  final installed = <String>[];

  /// Sem valor, a instalação nunca volta, como quando o Android encerra o app.
  UpdateError? error;

  @override
  Future<int> androidSdk() async => 34;

  @override
  Future<bool> canInstall() async => allowed;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return allowed = allows;
  }

  @override
  Future<void> install(String path) async {
    installed.add(path);
    if (error case final error?) throw UpdateException(error);
    await Completer<void>().future;
  }
}

class FakeUpdatePreferences implements UpdatePreferences {
  DeclinedUpdate? declined;

  @override
  Future<DeclinedUpdate?> readDeclined() async => declined;

  @override
  Future<void> decline(DeclinedUpdate declined) async =>
      this.declined = declined;
}

/// Atualização do app em memória, com a versão 1.1.1 instalada.
class UpdateTestHarness {
  final source = FakeVersionSource();
  final downloader = FakeDownloader();
  final installer = FakeInstaller();
  final preferences = FakeUpdatePreferences();
  DateTime now = DateTime(2026, 12, 20, 9);

  late final controller = AppUpdateController(
    source: source,
    downloader: downloader,
    installer: installer,
    preferences: preferences,
    installedVersion: () async => '1.1.1',
    now: () => now,
  );

  AppDependencies addTo(AppDependencies base) => AppDependencies(
    users: base.users,
    animals: base.animals,
    breeds: base.breeds,
    events: base.events,
    farms: base.farms,
    localProfiles: base.localProfiles,
    animalStatuses: base.animalStatuses,
    auth: base.auth,
    appearance: base.appearance,
    herd: base.herd,
    update: controller,
  );
}
