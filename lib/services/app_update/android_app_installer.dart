import 'dart:io';

import 'package:flutter/services.dart';

import 'app_update.dart';

/// Instalação pelo Android (`AppUpdateChannel.kt`).
class AndroidAppInstaller implements AppInstaller {
  static const _channel = MethodChannel('rau.otavio.vet_plus/app_update');

  /// Pasta do instalador, no cache do app; esvaziada em cada abertura.
  Future<Directory> folder() async =>
      Directory((await _channel.invokeMethod<String>('folder'))!);

  @override
  Future<int> androidSdk() async =>
      (await _channel.invokeMethod<int>('androidSdk'))!;

  @override
  Future<bool> canInstall() async =>
      await _channel.invokeMethod<bool>('canInstall') ?? false;

  @override
  Future<bool> requestPermission() async =>
      await _channel.invokeMethod<bool>('requestPermission') ?? false;

  @override
  Future<void> install(String path) async {
    try {
      await _channel.invokeMethod<void>('install', {'path': path});
    } on PlatformException catch (error) {
      throw UpdateException(switch (error.code) {
        'cancelled' => UpdateError.refused,
        'no_space' => UpdateError.noSpace,
        _ => UpdateError.installFailed,
      });
    }
  }
}
