import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/app_version.dart';
import '../services/app_update/app_update.dart';

enum UpdateStage {
  idle,
  checking,
  upToDate,
  checkFailed,

  /// Há uma versão nova para oferecer.
  available,

  /// A pessoa preferiu não atualizar agora.
  declined,
  downloading,

  /// Baixada e conferida, esperando um momento seguro para instalar.
  ready,
  installing,

  /// O download ou a instalação falhou; ver [AppUpdateController.error].
  failed,
}

/// Procura, baixa e instala a versão nova (spec 010).
class AppUpdateController extends ChangeNotifier {
  AppUpdateController({
    required this.source,
    required this.downloader,
    required this.installer,
    required this.preferences,
    required this.installedVersion,
    this.now = DateTime.now,
  });

  final PublishedVersionSource source;
  final UpdateDownloader downloader;
  final AppInstaller installer;
  final UpdatePreferences preferences;
  final Future<String> Function() installedVersion;
  final DateTime Function() now;

  UpdateStage get stage => _stage;
  UpdateStage _stage = UpdateStage.idle;

  /// Versão encontrada; existe de [UpdateStage.available] em diante.
  PublishedVersion? get version => _version;
  PublishedVersion? _version;

  AppVersion? get installed => _installed;
  AppVersion? _installed;

  /// Porcentagem baixada.
  int get progress => _progress;
  int _progress = 0;

  UpdateError? get error => _error;
  UpdateError? _error;

  bool get isUpdating => switch (_stage) {
    UpdateStage.downloading ||
    UpdateStage.ready ||
    UpdateStage.installing => true,
    _ => false,
  };

  String? _path;
  String? _checkedOn;
  bool _asked = false;
  Future<void>? _check;

  /// Procura uma versão nova.
  ///
  /// Com [asked], a pessoa pediu: uma versão recusada hoje volta a ser
  /// oferecida.
  Future<void> check({bool asked = false}) {
    if (isUpdating) return Future.value();
    _asked = _asked || asked;
    return _check ??= _runCheck().whenComplete(() {
      _check = null;
      _asked = false;
    });
  }

  /// O app continuou aberto de um dia para o outro: procura de novo.
  void resumed() {
    final quiet = switch (_stage) {
      UpdateStage.idle ||
      UpdateStage.upToDate ||
      UpdateStage.checkFailed ||
      UpdateStage.declined => true,
      _ => false,
    };
    if (quiet && _checkedOn != _today) unawaited(check());
  }

  Future<void> _runCheck() async {
    _checkedOn = _today;
    _change(UpdateStage.checking);
    try {
      final installed = _installed = AppVersion.tryParse(
        await installedVersion(),
      );
      final published = await source.latest();
      if (installed == null || published == null) {
        return _change(UpdateStage.checkFailed);
      }
      final isNew =
          published.version > installed &&
          await installer.androidSdk() >= published.minAndroidSdk;
      if (!isNew) return _change(UpdateStage.upToDate);
      final declinedToday = await _wasDeclinedToday(published.version);
      _version = published;
      // `_asked` pode ter mudado durante a consulta.
      _change(
        declinedToday && !_asked ? UpdateStage.declined : UpdateStage.available,
      );
    } catch (error) {
      debugPrint('Update check failed: $error');
      _change(UpdateStage.checkFailed);
    }
  }

  Future<bool> _wasDeclinedToday(AppVersion version) async {
    try {
      final declined = await preferences.readDeclined();
      return declined?.version == version && declined?.day == _today;
    } catch (error) {
      // Sem a recusa, o pior caso é perguntar de novo.
      debugPrint('Could not read the declined update: $error');
      return false;
    }
  }

  /// "Agora não", cancelar o download ou dispensar um erro.
  Future<void> decline() async {
    final version = _version;
    if (version == null) return;
    downloader.cancel();
    _path = null;
    _change(UpdateStage.declined);
    try {
      await downloader.discard();
      await preferences.decline((version: version.version, day: _today));
    } catch (error) {
      debugPrint('Could not save the declined update: $error');
    }
  }

  Future<void> download() async {
    final version = _version;
    if (version == null || isUpdating) return;
    _progress = 0;
    _change(UpdateStage.downloading);
    try {
      _path = await downloader.download(version, onProgress: _onProgress);
      // Cancelado no último instante.
      if (_stage != UpdateStage.downloading) {
        _path = null;
        await downloader.discard();
        return;
      }
      _change(UpdateStage.ready);
    } on UpdateException catch (exception) {
      if (exception.error != UpdateError.cancelled) _fail(exception.error);
    } catch (error) {
      debugPrint('Update download failed: $error');
      _fail(UpdateError.network);
    }
  }

  void _onProgress(double value) {
    final percent = (value * 100).floor().clamp(0, 100);
    if (percent != _progress && _stage == UpdateStage.downloading) {
      _progress = percent;
      notifyListeners();
    }
  }

  /// Instala o arquivo conferido. O Android encerra o app; só volta em erro.
  Future<void> install() async {
    final path = _path;
    if (path == null || _stage != UpdateStage.ready) return;
    _change(UpdateStage.installing);
    UpdateError error;
    try {
      await installer.install(path);
      error = UpdateError.installFailed;
    } on UpdateException catch (exception) {
      error = exception.error;
    } catch (exception) {
      debugPrint('Update install failed: $exception');
      error = UpdateError.installFailed;
    }
    // Se a pessoa só não confirmou, o arquivo ainda serve.
    if (error != UpdateError.refused) {
      _path = null;
      await downloader.discard();
    }
    _fail(error);
  }

  /// Tenta de novo de onde parou: instala o que já foi baixado ou baixa.
  Future<void> retry() async {
    if (_stage != UpdateStage.failed) return;
    if (_path != null) return _change(UpdateStage.ready);
    await download();
  }

  void _fail(UpdateError error) {
    _error = error;
    _change(UpdateStage.failed);
  }

  void _change(UpdateStage stage) {
    _stage = stage;
    if (stage != UpdateStage.failed) _error = null;
    notifyListeners();
  }

  String get _today {
    final day = now();
    String two(int value) => value.toString().padLeft(2, '0');
    return '${day.year}-${two(day.month)}-${two(day.day)}';
  }
}
