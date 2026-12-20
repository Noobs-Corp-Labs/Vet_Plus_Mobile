import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/dart.dart';
import 'package:flutter/foundation.dart';

import '../../models/app_version.dart';
import 'app_update.dart';

/// Abre [url] só por conexão segura, inclusive em cada redirecionamento.
///
/// [allowHttp] existe para os testes com servidor local.
Future<HttpClientResponse> _open(
  HttpClient client,
  Uri url, {
  required bool allowHttp,
}) async {
  var target = url;
  for (var redirects = 0; redirects <= 5; redirects++) {
    if (!target.isScheme('https') && !(allowHttp && target.isScheme('http'))) {
      throw HttpException('Endereço sem HTTPS', uri: target);
    }
    final request = await client.getUrl(target);
    request.followRedirects = false;
    final response = await request.close();
    if (response.statusCode == HttpStatus.ok) return response;
    final location = response.headers.value(HttpHeaders.locationHeader);
    if (!response.isRedirect || location == null) {
      throw HttpException('Resposta ${response.statusCode}', uri: target);
    }
    await response.drain<void>();
    target = target.resolve(location);
  }
  throw HttpException('Redirecionamentos demais', uri: url);
}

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
    final client = HttpClient()..userAgent = null;
    try {
      final text = await _read(client).timeout(timeout);
      return PublishedVersion.tryParse(text, officialOnly: officialOnly);
    } catch (error) {
      // Sem internet, site fora do ar ou resposta estranha: dá no mesmo.
      debugPrint('Version check failed: $error');
      return null;
    } finally {
      client.close(force: true);
    }
  }

  Future<String> _read(HttpClient client) async {
    final response = await _open(client, url, allowHttp: !officialOnly);
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in response) {
      bytes.add(chunk);
      if (bytes.length > _maxBytes) {
        throw HttpException('Resposta grande demais', uri: url);
      }
    }
    return utf8.decode(bytes.takeBytes());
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
    final response = await _open(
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
