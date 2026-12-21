import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/models/user.dart';
import 'package:vet_plus/services/auth_service.dart';
import 'package:vet_plus/services/local_store_exception.dart';
import 'package:vet_plus/services/password_hasher.dart';

import 'support/auth_test_doubles.dart';
import 'support/herd_samples.dart';

void main() {
  test(
    'migração interrompida no vínculo não grava a senha e pode ser refeita',
    () async {
      const hasher = PasswordHasher();
      final secret = await hasher.hash('Senha123', iterations: 1000);
      final farms = FakeFarmRepository();
      final calls = <String>[];
      var failLink = true;

      final service = AuthService(
        users: FakeUserRepository(),
        profiles: FakeLocalProfileRepository(const <UserResponse>[]),
        farms: farms,
        session: FakeSessionStorage(),
        hasher: hasher,
        saveCredentials: (_, _, _) async => calls.add('senha'),
        linkRecords: (farmId) async {
          if (failLink) {
            throw const LocalStoreException('interrompido');
          }
          calls.add('vinculo $farmId');
        },
      );
      Future<void> migrate() => service.completeMigration(
        owner: ana,
        farmName: 'Boa Vista',
        password: secret,
        recovery: secret,
      );

      await expectLater(migrate(), throwsA(isA<LocalStoreException>()));
      expect(calls, isEmpty);

      failLink = false;
      await migrate();
      expect(calls, ['vinculo f1', 'senha']);
      expect(farms.farms, hasLength(1));
    },
  );
}
