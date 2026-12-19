import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

/// Entrada e saída de arquivos do rebanho (`contracts/app-interfaces.md` da
/// spec 009). Os caminhos são cópias no cache do app, apagadas na próxima
/// abertura se sobrarem.
abstract interface class HerdFileGateway {
  /// `false` se a pessoa cancelar.
  Future<bool> save(Uint8List bytes, String name);

  /// `false` se nenhum app for escolhido.
  Future<bool> share(Uint8List bytes, String name);

  /// `null` se a pessoa cancelar.
  Future<String?> pick();

  Future<Uint8List> read(String path);

  Future<void> discard(String path);

  /// Arquivo tocado em outro app que abriu o Vet Plus.
  Future<String?> takeInitial();

  /// Arquivos tocados em outro app com o Vet Plus já aberto.
  Stream<String> get incoming;
}

class AndroidHerdFileGateway implements HerdFileGateway {
  AndroidHerdFileGateway() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'incoming') {
        _incoming.add(call.arguments as String);
      }
    });
  }

  static const _channel = MethodChannel('rau.otavio.vet_plus/herd_file');
  final _incoming = StreamController<String>.broadcast();

  @override
  Future<bool> save(Uint8List bytes, String name) => _send('save', bytes, name);

  @override
  Future<bool> share(Uint8List bytes, String name) =>
      _send('share', bytes, name);

  @override
  Future<String?> pick() => _channel.invokeMethod<String>('pick');

  @override
  Future<Uint8List> read(String path) => File(path).readAsBytes();

  @override
  Future<void> discard(String path) async {
    final file = File(path);
    if (file.existsSync()) {
      await file.delete();
    }
  }

  @override
  Future<String?> takeInitial() =>
      _channel.invokeMethod<String>('takeInitial');

  @override
  Stream<String> get incoming => _incoming.stream;

  Future<bool> _send(String method, Uint8List bytes, String name) async =>
      await _channel.invokeMethod<bool>(method, {
        'bytes': bytes,
        'name': name,
      }) ??
      false;
}
