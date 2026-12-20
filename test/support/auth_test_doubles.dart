import 'package:vet_plus/models/farm.dart';
import 'package:vet_plus/models/herd.dart';
import 'package:vet_plus/models/auth_state.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/models/breed.dart';
import 'package:vet_plus/models/event.dart';
import 'package:vet_plus/models/user.dart';
import 'package:vet_plus/providers/auth_provider.dart';
import 'package:vet_plus/repositories/farm_repository.dart';
import 'package:vet_plus/repositories/local_profile_repository.dart';
import 'package:vet_plus/repositories/vet_plus_repository.dart';
import 'package:vet_plus/services/app_dependencies.dart';
import 'package:vet_plus/services/auth_service.dart';
import 'package:vet_plus/services/password_hasher.dart';
import 'package:vet_plus/services/session_storage.dart';

import 'appearance_fakes.dart';

/// Repositórios em memória compartilhados pelos testes das telas de acesso.
///
/// Usa `noSuchMethod` para tolerar membros da interface não exercitados pelos
/// testes; apenas os métodos consumidos por `AuthService`, `SessionController`
/// e pelas telas são implementados de verdade.

/// `UserRepository`: grava o cadastro e devolve o perfil criado.
class FakeUserRepository implements UserRepository {
  FakeUserRepository({this.createdId = 'p1'});

  final String createdId;
  UserRegistration? lastRegistration;

  @override
  Future<UserResponse> register(
    UserRegistration registration, {
    required HashedSecret password,
    required HashedSecret recovery,
  }) async {
    lastRegistration = registration;
    lastPassword = password;
    lastRecovery = recovery;
    return UserResponse(
      id: createdId,
      email: registration.email,
      name: registration.name,
      isActive: true,
      isAdmin: false,
      hasPassword: true,
    );
  }

  /// Últimos segredos recebidos, para os testes verificarem que o texto puro
  /// da senha nunca chega ao repositório.
  HashedSecret? lastPassword;
  HashedSecret? lastRecovery;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

/// `LocalProfileRepository`: lista configurável de perfis locais.
class FakeLocalProfileRepository implements LocalProfileRepository {
  FakeLocalProfileRepository(this.profiles);

  final List<UserResponse> profiles;

  @override
  Future<List<UserResponse>> listLocalProfiles() async => profiles;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

/// `FarmRepository` em memória: cria fazendas e resolve a do perfil.
class FakeFarmRepository implements FarmRepository {
  final List<Farm> farms = <Farm>[];
  int _seq = 0;

  @override
  Future<Farm> createFarm(FarmCreate farm, Author owner) async {
    _seq++;
    final created = Farm(
      id: 'f$_seq',
      name: farm.name,
      description: farm.description,
      ownerProfileId: owner.id,
      createdBy: owner,
    );
    farms.add(created);
    return created;
  }

  @override
  Future<List<Farm>> listFarms(String profileId) async => [
    for (final farm in farms)
      if (farm.ownerProfileId == profileId) farm,
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

/// `SessionStorage` em memória, espelhando `session/device`.
class FakeSessionStorage implements SessionStorage {
  FakeSessionStorage({this.profileId, this.active = false});

  String? profileId;
  bool active;

  @override
  Future<SessionState?> read() async {
    final id = profileId;
    if (id == null) {
      return null;
    }
    return SessionState(profileId: id, active: active);
  }

  @override
  Future<void> setActive(String id) async {
    profileId = id;
    active = true;
  }

  @override
  Future<void> setInactive() async {
    active = false;
  }
}

/// `AnimalRepository` vazio (listas vazias para as telas de lista).
class FakeAnimalRepository implements AnimalRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #listAnimals) {
      return Future<List<Animal>>.value(const <Animal>[]);
    }
    return super.noSuchMethod(invocation);
  }
}

/// `BreedRepository` vazio.
class FakeBreedRepository implements BreedRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #listBreeds) {
      return Future<List<Breed>>.value(const <Breed>[]);
    }
    return super.noSuchMethod(invocation);
  }
}

/// `EventRepository` vazio.
class FakeEventRepository implements EventRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #listForAnimal) {
      return Future<List<Event>>.value(const <Event>[]);
    }
    if (invocation.memberName == #authorshipsByAnimal) {
      return Future<Map<String, List<Authorship>>>.value(const {});
    }
    return super.noSuchMethod(invocation);
  }
}

/// Conjunto pronto de dependências + fakes para os testes de tela.
class AuthTestHarness {
  AuthTestHarness({
    List<UserResponse>? profiles,
    Future<StoredCredentials?> Function(String profileId)? credentials,
    this.profileId = 'p1',
  }) : fakeProfiles = FakeLocalProfileRepository(
         profiles ??
             <UserResponse>[
               UserResponse(
                 id: profileId,
                 email: 'ana@fazenda.com',
                 name: 'Ana',
                 isActive: true,
                 isAdmin: false,
                 hasPassword: true,
               ),
             ],
       ) {
    authService = AuthService(
      users: fakeUsers,
      profiles: fakeProfiles,
      farms: fakeFarms,
      session: fakeSession,
      hasher: hasher,
      loadStoredCredentials: credentials == null
          ? null
          : (id) => credentials(id),
    );
    controller = SessionController(
      authService: authService,
      hasher: hasher,
      now: DateTime.now,
    );
    dependencies = AppDependencies(
      users: fakeUsers,
      animals: fakeAnimals,
      breeds: fakeBreeds,
      events: fakeEvents,
      farms: fakeFarms,
      localProfiles: fakeProfiles,
      animalStatuses: null,
      auth: controller,
      appearance: fakeAppearance(themePreferences),
    );
  }

  final String profileId;
  final PasswordHasher hasher = const PasswordHasher();
  final FakeUserRepository fakeUsers = FakeUserRepository();
  final FakeLocalProfileRepository fakeProfiles;
  final FakeFarmRepository fakeFarms = FakeFarmRepository();
  final FakeSessionStorage fakeSession = FakeSessionStorage();
  final FakeAnimalRepository fakeAnimals = FakeAnimalRepository();
  final FakeBreedRepository fakeBreeds = FakeBreedRepository();
  final FakeEventRepository fakeEvents = FakeEventRepository();
  final FakeThemePreferences themePreferences = FakeThemePreferences();

  late final AuthService authService;
  late final SessionController controller;
  late final AppDependencies dependencies;

  Future<void> loadInitial() => controller.loadInitial();
}
