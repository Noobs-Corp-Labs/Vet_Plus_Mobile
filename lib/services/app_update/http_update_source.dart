import 'dart:async';
import 'dart:io';

import 'package:cryptography/dart.dart';
import 'package:flutter/foundation.dart';

import '../../models/app_version.dart';
import '../https_get.dart';
import 'app_update.dart';

/// Lê o `version.json` do site do Vet Plus.
class HttpPublishedVersionSource implements PublishedVersionSource {
  HttpPublishedVersionSource(
    this.url, {
    this.officialOnly = true,
    this.timeout = const Duration(seconds: 10),
  });

  final Uri url;
  final bool officialOnly;

  /// Tempo máximo da consulta inteira.
  final Duration timeout;

  static const _maxBytes = 64 * 1024;

  @override
  Future<PublishedVersion?> latest() async {
    try {
      final text = await readHttpsText(
        url,
        allowHttp: !officialOnly,
        maxBytes: _maxBytes,
        timeout: timeout,
      );
      return PublishedVersion.tryParse(text, officialOnly: officialOnly);
    } catch (error) {
      // Sem internet, site fora do ar ou resposta estranha: dá no mesmo.
      debugPrint('Version check failed: $error');
      return null;
    }
  }
}

/// Baixa o instalador para [folder] e confere se é o publicado.
class HttpUpdateDownloader implements UpdateDownloader {
  HttpUpdateDownloader(
    this.folder, {
    this.officialOnly = true,
    this.timeout = const Duration(seconds: 30),
  });

  final Future<Directory> Function() folder;
  final bool officialOnly;

  /// Tempo máximo sem receber dados.
  final Duration timeout;

  static const _noSpaceOnDevice = 28;

  HttpClient? _client;
  bool _cancelled = false;

  Future<File> _file() async => File('${(await folder()).path}/vet-plus.apk');

  @override
  Future<String> download(
    PublishedVersion version, {
    required ValueChanged<double> onProgress,
  }) async {
    final client = _client = HttpClient()..userAgent = null;
    _cancelled = false;
    try {
      final file = await _file();
      await _save(client, version, file, onProgress);
      return file.path;
    } catch (error) {
      // Cancelar fecha o cliente, e o `HttpClient` fechado lança `StateError`.
      debugPrint('Update download failed: $error');
      await discard();
      throw UpdateException(_cancelled ? UpdateError.cancelled : _kind(error));
    } finally {
      client.close(force: true);
      _client = null;
    }
  }

  Future<void> _save(
    HttpClient client,
    PublishedVersion version,
    File file,
    ValueChanged<double> onProgress,
  ) async {
    final response = await openHttps(
      client,
      version.apkUrl,
      allowHttp: !officialOnly,
    ).timeout(timeout);
    await file.parent.create(recursive: true);
    final output = await file.open(mode: FileMode.writeOnly);
    final hash = const DartSha256().newHashSink();
    var received = 0;
    try {
      await for (final chunk in response.timeout(timeout)) {
        received += chunk.length;
        if (_cancelled || received > version.size) break;
        hash.add(chunk);
        await output.writeFrom(chunk);
        onProgress(received / version.size);
      }
      await output.flush();
    } finally {
      await output.close();
    }
    if (_cancelled) throw const UpdateException(UpdateError.cancelled);
    hash.close();
    final digest = [
      for (final byte in hash.hashBytes) byte.toRadixString(16).padLeft(2, '0'),
    ].join();
    if (received < version.size) {
      throw const UpdateException(UpdateError.network);
    }
    if (received > version.size || digest != version.sha256) {
      throw const UpdateException(UpdateError.corrupt);
    }
  }

  static UpdateError _kind(Object error) => switch (error) {
    UpdateException(:final error) => error,
    FileSystemException(osError: OSError(errorCode: _noSpaceOnDevice)) =>
      UpdateError.noSpace,
    _ => UpdateError.network,
  };

  @override
  void cancel() {
    _cancelled = true;
    _client?.close(force: true);
  }

  @override
  Future<void> discard() async {
    final file = await _file();
    if (file.existsSync()) await file.delete();
  }
}
