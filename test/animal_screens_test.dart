import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/status_chip.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/models/auth_state.dart';
import 'package:vet_plus/models/breed.dart';
import 'package:vet_plus/models/event.dart';
import 'package:vet_plus/models/farm.dart';
import 'package:vet_plus/models/user.dart';
import 'package:vet_plus/providers/animal_provider.dart';
import 'package:vet_plus/providers/animal_status_provider.dart';
import 'package:vet_plus/providers/auth_provider.dart';
import 'package:vet_plus/repositories/farm_repository.dart';
import 'package:vet_plus/repositories/local_profile_repository.dart';
import 'package:vet_plus/repositories/vet_plus_repository.dart';
import 'package:vet_plus/screens/animal_detail_screen.dart';
import 'package:vet_plus/screens/animal_list_screen.dart';
import 'package:vet_plus/screens/create_animal_screen.dart';
import 'package:vet_plus/services/api_client.dart';
import 'package:vet_plus/services/app_dependencies.dart';
import 'package:vet_plus/services/auth_service.dart';
import 'package:vet_plus/services/password_hasher.dart';
import 'package:vet_plus/services/session_storage.dart';

const _breedId = '507f1f77bcf86cd799439011';

Breed _breed() => Breed(
  id: _breedId,
  name: 'Holandesa',
  type: 'Taurina',
  predominantColors: const ['Preto e branco'],
  temperament: 'Calmo',
  morphology: const {},
  production: const {},
  reproduction: const {},
  adaptation: const {},
  health: const {},
  efficiency: const {},
);

Animal _animal(String id) => Animal(
  id: id,
  earTag: 'BR123',
  breed: _breed(),
  name: 'Mimosa',
  description: 'Animal leiteiro',
  birthDate: DateTime(2023, 2, 3),
  status: 'Disponivel',
);

class _FakeRepositories
    implements
        UserRepository,
        AnimalRepository,
        BreedRepository,
        AnimalStatusRepository,
        EventRepository {
  List<Animal> animals = [_animal('animal-1')];
  List<Breed> breeds = [_breed()];
  List<String> statuses = const [
    'Disponivel',
    'Lactante',
    'Gravida',
    'Inseminada',
    'Fim da Vida',
  ];
  Object? listFailure;
  Object? createFailure;
  String? requestedEventAnimalId;
  AnimalCreate? submittedAnimal;

  @override
  Future<UserResponse> register(
    UserRegistration registration, {
    required HashedSecret password,
    required HashedSecret recovery,
  }) async => throw StateError('User registration is outside this test.');

  @override
  Future<List<Animal>> listAnimals() async {
    final error = listFailure;
    if (error != null) {
      throw error;
    }
    return animals;
  }

  @override
  Future<Animal> getAnimal(String identifier) async =>
      animals.firstWhere((animal) => animal.id == identifier);

  @override
  Future<Animal> createAnimal(AnimalCreate animal) async {
    final error = createFailure;
    if (error != null) {
      throw error;
    }
    submittedAnimal = animal;
    final created = Animal(
      id: 'animal-created',
      earTag: animal.earTag,
      breed: breeds.singleWhere((breed) => breed.id == animal.breedId),
      name: animal.name,
      description: animal.description,
      birthDate: animal.birthDate,
      status: animal.status ?? 'Disponivel',
    );
    animals = [...animals, created];
    return created;
  }

  @override
  Future<List<Breed>> listBreeds() async => breeds;

  @override
  Future<Breed> getBreed(String identifier) async =>
      breeds.singleWhere((breed) => breed.id == identifier);

  @override
  Future<List<String>> listAnimalStatuses() async => statuses;

  @override
  Future<List<Event>> listForAnimal(String animalId) async {
    requestedEventAnimalId = animalId;
    return [];
  }

  @override
  Future<Event> createEvent(EventCreate event) async =>
      throw StateError('Event creation is outside this test.');
}

/// Fazenda em memória — o teste de telas de animal não exercita cadastro.
class _FakeFarmRepository implements FarmRepository {
  Farm? _farm;

  @override
  Future<Farm> createFarm(FarmCreate farm, String ownerProfileId) async {
    final created = Farm(
      id: 'farm-test',
      name: farm.name,
      description: farm.description,
      ownerProfileId: ownerProfileId,
    );
    _farm = created;
    return created;
  }

  @override
  Future<Farm?> getFarmForProfile(String ownerProfileId) async => _farm;
}

/// Sessão em memória (a interface existe justamente para isto).
class _FakeSessionStorage implements SessionStorage {
  SessionState? _state;

  @override
  Future<SessionState?> read() async => _state;

  @override
  Future<void> setActive(String profileId) async {
    _state = SessionState(profileId: profileId, active: true);
  }

  @override
  Future<void> setInactive() async {
    final current = _state;
    _state = current == null
        ? null
        : SessionState(profileId: current.profileId, active: false);
  }
}

/// Perfis em memória — as telas de animal não leem perfis locais.
class _FakeLocalProfileRepository implements LocalProfileRepository {
  @override
  Future<List<UserResponse>> listLocalProfiles() async => const [];
}

AnimalProvider _provider(_FakeRepositories repositories) =>
    AnimalProvider(animals: repositories, breeds: repositories);

AppDependencies _dependencies(_FakeRepositories repositories) =>
    AppDependencies(
      users: repositories,
      animals: repositories,
      breeds: repositories,
      events: repositories,
      farms: _FakeFarmRepository(),
      animalStatuses: repositories,
      auth: _auth(repositories),
    );

/// `SessionController` real sobre um `AuthService` de fakes vazios: as telas
/// testadas aqui não usam autenticação, apenas recebem as dependências.
SessionController _auth(_FakeRepositories repositories) {
  const hasher = PasswordHasher();
  return SessionController(
    authService: AuthService(
      users: repositories,
      profiles: _FakeLocalProfileRepository(),
      farms: _FakeFarmRepository(),
      session: _FakeSessionStorage(),
      hasher: hasher,
    ),
    hasher: hasher,
    now: DateTime.now,
  );
}

void main() {
  testWidgets('animal list renders API-backed fields', (
    WidgetTester tester,
  ) async {
    final repositories = _FakeRepositories();
    await tester.pumpWidget(
      MaterialApp(
        home: AnimalListScreen(
          provider: _provider(repositories),
          dependencies: _dependencies(repositories),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mimosa'), findsOneWidget);
    // O card-resumo (mock 06) exibe raça, brinco e data no selo, e o status
    // como StatusChip com o rótulo acentuado — não mais como linha "Status: X".
    expect(find.text('Holandesa'), findsOneWidget);
    expect(find.text('Nº BR123'), findsOneWidget);
    expect(find.text('03/02/2023'), findsOneWidget);
    expect(find.text('Disponível'), findsOneWidget);
    expect(find.byType(StatusChip), findsOneWidget);
  });

  testWidgets('animal list distinguishes empty and error states', (
    WidgetTester tester,
  ) async {
    final emptyRepositories = _FakeRepositories()..animals = [];
    await tester.pumpWidget(
      MaterialApp(
        home: AnimalListScreen(
          provider: _provider(emptyRepositories),
          dependencies: _dependencies(emptyRepositories),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // FR-011 / mock 07: o estado vazio exibe ícone, título, texto de apoio e
    // ação de cadastro (Key 'async-state-empty-action').
    expect(find.byKey(const Key('async-state-empty')), findsOneWidget);
    expect(find.text('Nenhum animal por aqui ainda'), findsOneWidget);
    expect(
      find.text(
        'Cadastre o primeiro animal para acompanhar eventos e históricos.',
      ),
      findsOneWidget,
    );
    expect(find.text('Cadastrar animal'), findsOneWidget);
    expect(find.byKey(const Key('async-state-empty-action')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    final errorRepositories = _FakeRepositories()
      ..listFailure = const ApiClientException(
        statusCode: 503,
        message: 'Backend unavailable',
      );
    await tester.pumpWidget(
      MaterialApp(
        home: AnimalListScreen(
          provider: _provider(errorRepositories),
          dependencies: _dependencies(errorRepositories),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Backend unavailable'), findsOneWidget);
  });

  testWidgets('animal detail shows its current response fields', (
    WidgetTester tester,
  ) async {
    final repositories = _FakeRepositories();
    await tester.pumpWidget(
      MaterialApp(
        home: AnimalDetailScreen(
          animal: _animal('animal-1'),
          dependencies: _dependencies(repositories),
        ),
      ),
    );

    expect(find.text('Mimosa'), findsNWidgets(2));
    expect(find.text('BR123'), findsOneWidget);
    expect(find.text('Animal leiteiro'), findsOneWidget);
    expect(find.text('Holandesa'), findsOneWidget);
    // FR-008: o status é exibido como texto E como selo visual. O chip mostra
    // o rótulo acentuado ('Disponível'); o valor gravado ('Disponivel') é
    // preservado nos dados (FR-013) e não é renderizado.
    expect(find.text('Status'), findsOneWidget);
    expect(find.text('Disponível'), findsOneWidget);
    expect(find.byType(StatusChip), findsOneWidget);

    // O botão fica abaixo da dobra da viewport de teste (800x600): o
    // VetSecondaryButton é mais alto que o OutlinedButton anterior.
    await tester.ensureVisible(find.text('EVENTOS'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('EVENTOS'));
    await tester.pumpAndSettle();
    expect(find.text('Eventos de Mimosa'), findsOneWidget);
    expect(repositories.requestedEventAnimalId, 'animal-1');
  });

  testWidgets('create form validates required data before submission', (
    WidgetTester tester,
  ) async {
    final repositories = _FakeRepositories();
    await tester.pumpWidget(
      MaterialApp(
        home: CreateAnimalScreen(
          provider: _provider(repositories),
          statusProvider: AnimalStatusProvider(repositories),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('CADASTRAR ANIMAL'));
    await tester.tap(find.text('CADASTRAR ANIMAL'));
    await tester.pump();

    expect(find.text('Informe o nome do animal.'), findsOneWidget);
    expect(find.text('Selecione uma raça.'), findsOneWidget);
    expect(find.text('Informe a data de nascimento.'), findsOneWidget);
    expect(repositories.submittedAnimal, isNull);
  });

  testWidgets(
    'create form submits the selected breed ID and refreshes the list',
    (WidgetTester tester) async {
      final repositories = _FakeRepositories()..animals = [];
      final provider = _provider(repositories);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('pt', 'BR'),
          supportedLocales: const [Locale('pt', 'BR')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: CreateAnimalScreen(
            provider: provider,
            statusProvider: AnimalStatusProvider(repositories),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('animal-name')), 'Mimosa');
      await tester.enterText(
        find.byKey(const Key('animal-description')),
        'Animal leiteiro',
      );
      await tester.enterText(find.byKey(const Key('animal-ear-tag')), 'br123');
      await tester.tap(find.byKey(const Key('vet-date-field-calendar')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('15'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byType(DropdownButtonFormField<String>).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Holandesa').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byType(DropdownButtonFormField<String>).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<String>).last);
      await tester.pumpAndSettle();
      for (final status in repositories.statuses) {
        expect(find.text(status), findsWidgets);
      }
      await tester.tap(find.text('Lactante'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('CADASTRAR ANIMAL'));
      await tester.tap(find.text('CADASTRAR ANIMAL'));
      await tester.pumpAndSettle();

      expect(repositories.submittedAnimal?.breedId, _breedId);
      expect(repositories.submittedAnimal?.earTag, 'BR123');
      expect(repositories.submittedAnimal?.status, 'Lactante');
      expect(provider.animals.single.name, 'Mimosa');
      expect(find.text('Animal cadastrado com sucesso.'), findsOneWidget);
    },
  );
}
