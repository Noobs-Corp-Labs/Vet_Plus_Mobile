import 'package:flutter/foundation.dart';

import '../../models/app_version.dart';

/// Contratos da atualização pelo app: `contracts/app-interfaces.md` da spec 010.

enum UpdateError {
  /// Sem internet, ou o download parou.
  network,

  /// O arquivo baixado não é o publicado.
  corrupt,
  noSpace,

  /// A pessoa não confirmou a instalação.
  refused,

  /// Outra falha do Android, como assinatura diferente.
  installFailed,

  /// A pessoa cancelou o download.
  cancelled,
}

class UpdateException implements Exception {
  const UpdateException(this.error);

  final UpdateError error;

  @override
  String toString() => 'UpdateException: ${error.name}';
}

/// Versão recusada em "Agora não" e o dia da recusa, `aaaa-mm-dd`.
typedef DeclinedUpdate = ({AppVersion version, String day});

abstract interface class PublishedVersionSource {
  /// `null` sem internet ou com resposta inválida.
  Future<PublishedVersion?> latest();
}

abstract interface class UpdateDownloader {
  /// Baixa o instalador, confere tamanho e SHA-256 e devolve o caminho.
  ///
  /// [onProgress] vai de 0 a 1. Lança [UpdateException], já sem o arquivo.
  Future<String> download(
    PublishedVersion version, {
    required ValueChanged<double> onProgress,
  });

  void cancel();

  /// Apaga o instalador baixado.
  Future<void> discard();
}

abstract interface class AppInstaller {
  /// Versão da API do Android do aparelho.
  Future<int> androidSdk();

  /// Se o Android já autorizou o Vet Plus a instalar apps.
  Future<bool> canInstall();

  /// Abre a configuração do Android; completa quando a pessoa volta.
  Future<bool> requestPermission();

  /// Só completa com [UpdateException]: na instalação, o Android encerra o app.
  Future<void> install(String path);
}

abstract interface class UpdatePreferences {
  Future<DeclinedUpdate?> readDeclined();

  Future<void> decline(DeclinedUpdate declined);
}
