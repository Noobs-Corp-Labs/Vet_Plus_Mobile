import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/models/auth_state.dart';
import 'package:vet_plus/services/password_hasher.dart';

/// T004 — hash e verificação de senha (FR-001, research D2).
///
/// Usa iterações baixas (1000) para manter o teste rápido; o padrão de
/// produção é 600.000 e está gravado em cada [HashedSecret], não no serviço.
void main() {
  const PasswordHasher hasher = PasswordHasher();

  group('PasswordHasher', () {
    test('deriva HashedSecret com hash, salt, kdf e iterações', () async {
      final HashedSecret secret = await hasher.hash(
        'GoodPass1',
        iterations: 1000,
      );

      expect(secret.base64Hash, isNotEmpty);
      expect(secret.base64Salt, isNotEmpty);
      expect(secret.kdf, 'pbkdf2-hmac-sha256');
      expect(secret.iterations, 1000);
    });

    test('verify aceita a senha correta e recusa outra', () async {
      final HashedSecret secret = await hasher.hash(
        'GoodPass1',
        iterations: 1000,
      );

      expect(await hasher.verify('GoodPass1', secret), isTrue);
      expect(await hasher.verify('OutraSenha9', secret), isFalse);
    });

    test('dois hashes da mesma senha usam salts diferentes', () async {
      final HashedSecret a = await hasher.hash('GoodPass1', iterations: 1000);
      final HashedSecret b = await hasher.hash('GoodPass1', iterations: 1000);

      expect(a.base64Salt, isNot(equals(b.base64Salt)));
      expect(a.base64Hash, isNot(equals(b.base64Hash)));
    });
  });
}
