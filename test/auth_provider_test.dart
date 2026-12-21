import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/models/auth_state.dart';
import 'package:vet_plus/models/user.dart';
import 'package:vet_plus/providers/auth_provider.dart';
import 'package:vet_plus/repositories/farm_repository.dart';
import 'package:vet_plus/repositories/local_profile_repository.dart';
import 'package:vet_plus/repositories/vet_plus_repository.dart';
import 'package:vet_plus/services/auth_service.dart';
import 'package:vet_plus/services/local_store_exception.dart';
import 'package:vet_plus/services/password_hasher.dart';
import 'package:vet_plus/services/session_storage.dart';

import 'support/herd_fakes.dart';

/// T031 — SessionController: estados de abertura, bloqueio progressivo
/// (FR-019) e surfaço de erro de cadastro em pt-BR.
///
/// O `AuthService` real é substituído por um stub; o repositório nunca é
/// toqueado porque o stub não delega. O `PasswordHasher` é real (iterações
/// baixas não importam aqui: o controller usa o padrão de 600k apenas em
/// `registerStage1`, caminho coberto pelo teste de exceção que lança antes).

class _FakeSessionStorage implements SessionStorage {
  String? _activeProfileId;

  @override
  Future<SessionState?> read() async => _activeProfileId == null
      ? null
      : SessionState(profileId: _activeProfileId!, active: true);

  @override
  Future<void> setActive(String profileId) async {
    _activeProfileId = profileId;
  }

  @override
  Future<void> setInactive() async {
    _activeProfileId = null;
  }
}

class _ThrowingUserRepository implements UserRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('UserRepository não deveria ser usado');
}

class _ThrowingProfiles implements LocalProfileRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('LocalProfileRepository não deveria ser usado');
}

class _ThrowingFarmRepository implements FarmRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('FarmRepository não deveria ser usado');
}

class _StubAuthService extends AuthService {
  _StubAuthService()
    : super(
        users: _ThrowingUserRepository(),
        profiles: _ThrowingProfiles(),
        farms: _ThrowingFarmRepository(),
        session: _FakeSessionStorage(),
        hasher: const PasswordHasher(),
      );

  AuthSnapshot snapshot = const AuthSnapshot(
    status: SessionStatus.semUsuario,
    needsPasswordMigration: false,
  );

  bool loginResult = true;
  bool registerThrows = false;

  @override
  Future<AuthSnapshot> loadInitial() async => snapshot;

  @override
  Future<bool> login(String password) async => loginResult;

  @override
  Future<UserResponse> registerStage1(
    UserRegistration registration, {
    required HashedSecret password,
    required HashedSecret recovery,
  }) async {
    if (registerThrows) {
      throw const LocalStoreException('Este email já está cadastrado.');
    }
    return UserResponse(
      id: 'profile-1',
      email: registration.email,
      name: registration.name,
      isActive: true,
      isAdmin: false,
      hasPassword: true,
    );
  }

  @override
  Future<void> block() async {}
}

void main() {
  late DateTime clock;
  late _StubAuthService stub;
  late SessionController controller;

  setUp(() {
    clock = DateTime(2026, 12, 18, 10);
    stub = _StubAuthService();
    controller = SessionController(
      authService: stub,
      hasher: const PasswordHasher(),
      now: () => clock,
    );
  });

  group('estados de abertura', () {
    test('sem perfil → semUsuario', () async {
      stub.snapshot = const AuthSnapshot(
        status: SessionStatus.semUsuario,
        needsPasswordMigration: false,
      );

      await controller.loadInitial();

      expect(controller.status, SessionStatus.semUsuario);
    });

    test('perfil sem fazenda → etapa2Pendente com nome propagado', () async {
      stub.snapshot = const AuthSnapshot(
        status: SessionStatus.etapa2Pendente,
        needsPasswordMigration: false,
        profileName: 'Maria Souza',
      );

      await controller.loadInitial();

      expect(controller.status, SessionStatus.etapa2Pendente);
      expect(controller.profileName, 'Maria Souza');
    });

    test('fazenda e sessão inativa → bloqueado', () async {
      stub.snapshot = const AuthSnapshot(
        status: SessionStatus.bloqueado,
        needsPasswordMigration: false,
        profileName: 'Maria Souza',
        farms: [boaVista],
      );

      await controller.loadInitial();

      expect(controller.status, SessionStatus.bloqueado);
    });

    test('sessão ativa → autenticado', () async {
      stub.snapshot = const AuthSnapshot(
        status: SessionStatus.autenticado,
        needsPasswordMigration: false,
        profileName: 'Maria Souza',
        farms: [boaVista],
      );

      await controller.loadInitial();

      expect(controller.status, SessionStatus.autenticado);
    });
  });

  group('bloqueio progressivo (FR-019)', () {
    test(
      '5 erros seguidos bloqueiam por 30s; acerto zera o contador',
      () async {
        stub.snapshot = const AuthSnapshot(
          status: SessionStatus.bloqueado,
          needsPasswordMigration: false,
        );
        stub.loginResult = false;

        for (int i = 0; i < 5; i++) {
          expect(await controller.login('errada'), isFalse);
        }

        expect(controller.failedAttempts, 5);
        expect(controller.lockoutRemaining(), greaterThan(Duration.zero));

        // Ainda bloqueado: nova tentativa é recusada sem consultar o serviço.
        expect(await controller.login('errada'), isFalse);

        clock = clock.add(const Duration(seconds: 31));
        expect(controller.lockoutRemaining(), Duration.zero);

        stub.loginResult = true;
        expect(await controller.login('correta'), isTrue);
        expect(controller.failedAttempts, 0);
      },
    );
  });

  test('erro de cadastro vira mensagem pt-BR e retorna false', () async {
    stub.registerThrows = true;

    final ok = await controller.registerStage1(
      name: 'Maria Souza',
      email: 'maria@exemplo.com',
      password: 'GoodPass1',
      recoveryPhrase: 'cavalo branco',
    );

    expect(ok, isFalse);
    expect(controller.errorMessage, contains('Este email já está cadastrado.'));
  });
}
