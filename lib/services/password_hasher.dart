import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import '../models/auth_state.dart';

/// Derivação e verificação das senhas e palavras de recuperação do app.
///
/// Contrato: `specs/005-local-user-auth/contracts/local-auth.md` §2.
/// Decisões: `research.md` D1 (pacote `cryptography`, sem plugin nativo) e
/// D2 (PBKDF2-HMAC-SHA256, salt de 16 bytes, 600.000 iterações por padrão).
///
/// Nenhum segredo em texto puro sai deste serviço: só salt, hash e parâmetros.
class PasswordHasher {
  const PasswordHasher({this.defaultIterations = 600000});

  /// Iterações do PBKDF2 quando o chamador não informa outro valor.
  ///
  /// Calibrado para ~300 ms–1 s no aparelho alvo (research D2). O valor fica
  /// gravado no documento junto ao hash, então mudar este padrão NÃO invalida
  /// hashes já gravados: `verify` sempre usa as iterações do [HashedSecret].
  final int defaultIterations;

  /// Identificador do algoritmo gravado no documento (`kdf`).
  static const String kdfId = 'pbkdf2-hmac-sha256';

  /// Tamanho do salt em bytes.
  static const int saltLength = 16;

  static const int _bits = 256;
  static const int _macLength = _bits ~/ 8;

  /// Deriva um hash novo com salt aleatório.
  ///
  /// [iterations] permite ajustar o custo (testes usam valores baixos).
  Future<HashedSecret> hash(String secret, {int? iterations}) async {
    final int rounds = iterations ?? defaultIterations;
    _validateIterations(rounds);

    final Uint8List salt = _randomSalt();
    final List<int> derived = await _derive(secret, salt, rounds);

    return HashedSecret(
      base64Hash: base64Encode(derived),
      base64Salt: base64Encode(salt),
      kdf: kdfId,
      iterations: rounds,
    );
  }

  /// Confere [secret] contra um [HashedSecret] gravado.
  ///
  /// Retorna `false` — nunca lança — quando o registro está corrompido, usa
  /// outro algoritmo ou tem parâmetros inválidos. Falha fechada: um documento
  /// adulterado não pode virar acesso liberado.
  Future<bool> verify(String secret, HashedSecret stored) async {
    if (stored.kdf != kdfId) {
      return false;
    }

    final Uint8List salt;
    final Uint8List expected;
    try {
      salt = base64Decode(stored.base64Salt);
      expected = base64Decode(stored.base64Hash);
    } on FormatException {
      return false;
    }

    if (salt.isEmpty || expected.length != _macLength) {
      return false;
    }
    if (stored.iterations <= 0) {
      return false;
    }

    final List<int> derived =
        await _derive(secret, salt, stored.iterations);

    return _constantTimeEquals(derived, expected);
  }

  /// PBKDF2-HMAC-SHA256 sobre [secret] com [salt] e [iterations].
  ///
  /// O objeto [Pbkdf2] é criado por chamada porque as iterações do registro
  /// são parte do cálculo, não uma configuração fixa do serviço.
  Future<List<int>> _derive(
    String secret,
    List<int> salt,
    int iterations,
  ) {
    final Pbkdf2 pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: _bits,
    );

    return pbkdf2.deriveKey(
      secretKey: SecretKey(utf8.encode(secret)),
      nonce: salt,
    ).then((SecretKey key) => key.extractBytes());
  }

  static Uint8List _randomSalt() {
    final Random random = Random.secure();
    final Uint8List salt = Uint8List(saltLength);
    for (int i = 0; i < saltLength; i++) {
      salt[i] = random.nextInt(256);
    }
    return salt;
  }

  /// Comparação em tempo constante entre dois buffers de bytes.
  ///
  /// Percorre sempre o maior comprimento sem sair no primeiro byte diferente:
  /// o tempo de execução não depende de onde (ou se) divergem. Os hashes têm
  /// tamanho fixo de [_macLength], então o laço custa o mesmo para qualquer
  /// entrada válida.
  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) {
      return false;
    }
    int diff = 0;
    for (int i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  static void _validateIterations(int iterations) {
    if (iterations <= 0) {
      throw ArgumentError.value(
        iterations,
        'iterations',
        'Precisa ser maior que zero.',
      );
    }
  }
}
