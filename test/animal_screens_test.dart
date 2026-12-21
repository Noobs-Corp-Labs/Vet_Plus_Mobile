import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/status_chip.dart';
import 'package:vet_plus/components/animal_summary_card.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/models/animal_filters.dart';
import 'package:vet_plus/models/auth_state.dart';
import 'package:vet_plus/models/breed.dart';
import 'package:vet_plus/models/event.dart';
import 'package:vet_plus/models/farm.dart';
import 'package:vet_plus/models/herd.dart';
import 'package:vet_plus/models/user.dart';
import 'package:vet_plus/providers/animal_provider.dart';
import 'package:vet_plus/providers/animal_status_provider.dart';
import 'package:vet_plus/providers/auth_provider.dart';
import 'package:vet_plus/repositories/farm_repository.dart';
import 'package:vet_plus/repositories/local_profile_repository.dart';
import 'package:vet_plus/repositories/vet_plus_repository.dart';
import 'package:vet_plus/screens/animal_detail_screen.dart';
import 'package:vet_plus/screens/animal_events_screen.dart';
import 'package:vet_plus/screens/animal_list_screen.dart';
import 'package:vet_plus/screens/create_animal_screen.dart';
import 'package:vet_plus/services/api_client.dart';
import 'package:vet_plus/services/app_dependencies.dart';
import 'package:vet_plus/services/auth_service.dart';
import 'package:vet_plus/services/password_hasher.dart';
import 'package:vet_plus/services/session_storage.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';

import 'support/app_pump.dart';
import 'support/appearance_fakes.dart';
import 'support/herd_samples.dart';

const _farm = Farm(
  id: 'farm-test',
  name: 'Fazenda Boa Vista',
  ownerProfileId: 'profile-test',
);

const _aurora = Farm(
  id: 'farm-aurora',
  name: 'Sítio Aurora',
  ownerProfileId: 'profile-test',
);

const _breedId = '507f1f77bcf86cd799439011';

/// Base das idades determinísticas do detalhe (mock 09).
///
/// A tela calcula a idade com `DateTime.now()`; o teste deriva as datas
/// esperadas da mesma base para não apodrecer amanhã.
DateTime get _today => DateTime.now();

/// Desloca [months] meses para trás mantendo o dia quando ele existe no mês
/// de destino (fim de mês faz clamp para o último dia). O dia resultante nunca
/// excede o dia de hoje, então a contagem de meses completos é exatamente
/// [months] — sem a armadilha de "31 de março menos 3 meses".
DateTime _monthsBefore(DateTime today, int months) {
  final total = today.year * 12 + (today.month - 1) - months;
  final year = total ~/ 12;
  final month = total % 12 + 1;
  final lastDay = DateTime(year, month + 1, 0).day;
  return DateTime(year, month, today.day.clamp(1, lastDay));
}

/// Animal do detalhe com nascimento e campos opcionais controlados.
Animal _detailAnimal({
  required DateTime birthDate,
  String? earTag,
  String description = '',
}) => Animal(
  id: 'animal-detail',
  farmId: _farm.id,
  earTag: earTag,
  breed: _breed(),
  name: 'Mimosa',
  description: description,
  birthDate: birthDate,
  status: 'Disponivel',
);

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
  farmId: _farm.id,
  earTag: 'BR123',
  breed: _breed(),
  name: 'Mimosa',
  description: 'Animal leiteiro',
  birthDate: DateTime(2023, 2, 3),
  status: 'Disponivel',
);

/// Animal nomeado, para os cenários de busca/filtro/ordenação (mock 06).
Animal _named(
  String id,
  String name, {
  String? earTag,
  String status = 'Disponivel',
  String farmId = 'farm-test',
  List<Authorship> authorships = const [],
}) => Animal(
  id: id,
  farmId: farmId,
  earTag: earTag,
  breed: _breed(),
  name: name,
  description: 'Animal de teste',
  birthDate: DateTime(2023, 2, 3),
  status: status,
  authorships: authorships,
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
  Future<Animal> createAnimal(
    AnimalCreate animal, {
    required String farmId,
  }) async {
    final error = createFailure;
    if (error != null) {
      throw error;
    }
    submittedAnimal = animal;
    final created = Animal(
      id: 'animal-created',
      farmId: farmId,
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

  String? updatedId;

  @override
  Future<Animal> updateAnimal(String id, AnimalCreate animal) async {
    final error = createFailure;
    if (error != null) {
      throw error;
    }
    updatedId = id;
    submittedAnimal = animal;
    final updated = Animal(
      id: id,
      farmId: _farm.id,
      earTag: animal.earTag,
      breed: breeds.singleWhere((breed) => breed.id == animal.breedId),
      name: animal.name,
      description: animal.description,
      birthDate: animal.birthDate,
      status: animal.status!,
    );
    animals = [
      for (final current in animals) current.id == id ? updated : current,
    ];
    return updated;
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
  Future<Map<String, List<Authorship>>> authorshipsByAnimal() async => const {};

  @override
  Future<Event> createEvent(EventCreate event) async =>
      throw StateError('Event creation is outside this test.');
}

/// Fazenda em memória — o teste de telas de animal não exercita cadastro.
class _FakeFarmRepository implements FarmRepository {
  Farm? _farm;

  /// Semeia a fazenda do perfil: o cabeçalho da lista (mock 06) exibe o nome
  /// da fazenda vindo do `SessionController`.
  void seed(String name) {
    _farm = Farm(
      id: 'farm-test',
      name: name,
      description: '',
      ownerProfileId: 'profile-test',
    );
  }

  @override
  Future<Farm> createFarm(FarmCreate farm, Author owner) async {
    final created = Farm(
      id: 'farm-test',
      name: farm.name,
      description: farm.description,
      ownerProfileId: owner.id,
    );
    _farm = created;
    return created;
  }

  @override
  Future<List<Farm>> listFarms(String ownerProfileId) async => [?_farm];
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
  /// O perfil precisa ter senha: `AuthService.loadInitial` só devolve a
  /// fazenda do perfil quando o cadastro está completo (005).
  @override
  Future<List<UserResponse>> listLocalProfiles() async => const [
    UserResponse(
      id: 'profile-test',
      email: 'teste@vetplus.local',
      name: 'Teste',
      isActive: true,
      isAdmin: false,
      hasPassword: true,
    ),
  ];
}

AnimalProvider _provider(
  _FakeRepositories repositories, [
  List<Farm> farms = const [_farm],
]) => AnimalProvider(
  animals: repositories,
  breeds: repositories,
  events: repositories,
  farms: farms,
  owner: ana,
);

AppDependencies _dependencies(_FakeRepositories repositories) {
  final farms = _FakeFarmRepository()..seed('Fazenda Boa Vista');
  return AppDependencies(
    users: repositories,
    animals: repositories,
    breeds: repositories,
    events: repositories,
    farms: farms,
    animalStatuses: repositories,
    auth: _auth(repositories, farms),
    appearance: fakeAppearance(),
  );
}

/// `SessionController` real sobre um `AuthService` de fakes: as telas testadas
/// aqui não autenticam, mas o cabeçalho da lista exibe o nome da fazenda do
/// perfil, então a sessão precisa estar carregada.
SessionController _auth(_FakeRepositories repositories, FarmRepository farms) {
  const hasher = PasswordHasher();
  return SessionController(
    authService: AuthService(
      users: repositories,
      profiles: _FakeLocalProfileRepository(),
      farms: farms,
      session: _FakeSessionStorage(),
      hasher: hasher,
    ),
    hasher: hasher,
    now: DateTime.now,
  );
}

void main() {
  /// Monta a lista (mock 06) com o tema real — sem `VetPlusTokens` os
  /// componentes da fundação (004) quebram no `null check` dos tokens.
  Future<void> pumpList(
    WidgetTester tester,
    _FakeRepositories repositories, [
    List<Farm> farms = const [_farm],
  ]) async {
    await tester.binding.setSurfaceSize(const Size(800, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final dependencies = _dependencies(repositories);
    // O cabeçalho lê `farmName` do controller no primeiro build: a sessão
    // precisa estar carregada antes do pump.
    await dependencies.auth.loadInitial();
    await tester.pumpWidget(
      MaterialApp(
        theme: VetPlusTheme.light,
        home: AnimalListScreen(
          provider: _provider(repositories, farms),
          dependencies: dependencies,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Monta o cadastro (mock 08) como raiz — a configuração usada pelos testes
  /// de formulário: sem `AnimatedBuilder` ancestral no mesmo provider, o
  /// `initState` do cadastro não colide com o build (ver `loadBreeds`).
  Future<void> pumpCreate(
    WidgetTester tester,
    _FakeRepositories repositories,
    AnimalProvider provider,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final dependencies = _dependencies(repositories);
    await dependencies.auth.loadInitial();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: VetPlusTheme.light,
        home: CreateAnimalScreen(
          provider: provider,
          statusProvider: AnimalStatusProvider(repositories),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Monta a lista (mock 06) e navega ao cadastro pelo FAB, como no app:
  /// o pós-sucesso é `pop` de volta à lista (FR-009), então o formulário
  /// precisa estar sob a lista na pilha de navegação.
  Future<void> pumpListWithCreate(
    WidgetTester tester,
    _FakeRepositories repositories,
    AnimalProvider provider,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final dependencies = _dependencies(repositories);
    await dependencies.auth.loadInitial();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: VetPlusTheme.light,
        home: AnimalListScreen(provider: provider, dependencies: dependencies),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('fab-new-animal')));
    await tester.pumpAndSettle();
  }

  /// Monta o detalhe (mock 09) com o tema real e semear o calendário pt-BR
  /// que o `VetSecondaryButton`/`StatusChip` não precisam, mas a navegação
  /// para os eventos e o `ListView` sim.
  Future<void> pumpDetail(
    WidgetTester tester,
    _FakeRepositories repositories,
    Animal animal, [
    List<Farm> farms = const [_farm],
  ]) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: VetPlusTheme.light,
        home: AnimalDetailScreen(
          animal: animal,
          provider: _provider(repositories, farms),
          dependencies: _dependencies(repositories),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Preenche o formulário do mock 08 com dados válidos e envia.
  Future<void> fillValidForm(
    WidgetTester tester,
    _FakeRepositories repositories, {
    String name = 'Mimosa',
    String? earTag,
    String? status,
    String? typedBirth,
  }) async {
    await tester.enterText(find.byKey(const Key('animal-name')), name);
    await tester.enterText(
      find.byKey(const Key('animal-description')),
      'Animal leiteiro',
    );
    if (earTag != null) {
      await tester.enterText(find.byKey(const Key('animal-ear-tag')), earTag);
    }
    if (typedBirth != null) {
      await tester.enterText(
        find.byKey(const Key('animal-birth-date')),
        typedBirth,
      );
      await tester.pump();
    } else {
      await tester.tap(find.byKey(const Key('animal-birth-date-calendar')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('15'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(
      find.byType(DropdownButtonFormField<String>).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Holandesa').last);
    await tester.pumpAndSettle();
    if (status != null) {
      await tester.ensureVisible(
        find.byType(DropdownButtonFormField<String>).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<String>).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(status).last);
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(find.text('CADASTRAR ANIMAL'));
    await tester.tap(find.text('CADASTRAR ANIMAL'));
    await tester.pumpAndSettle();
  }

  testWidgets('animal list renders header, cards and count', (
    WidgetTester tester,
  ) async {
    final repositories = _FakeRepositories()
      ..animals = [
        _named('animal-1', 'Mimosa', earTag: 'BR123'),
        _named('animal-2', 'Abelha', status: 'Lactante'),
      ];
    await pumpList(tester, repositories);

    // Cabeçalho verde (mock 06): título, nome da fazenda, iniciais e filtros.
    expect(find.text('Animais'), findsOneWidget);
    expect(find.text('Fazenda Boa Vista'), findsOneWidget);
    expect(find.byKey(const Key('farm-initials-button')), findsOneWidget);
    expect(find.byKey(const Key('list-filters-toggle')), findsOneWidget);

    // Card-resumo (mock 06): raça, brinco e data no selo e status como
    // StatusChip com o rótulo acentuado — não mais a linha "Status: X".
    expect(find.text('Mimosa'), findsOneWidget);
    expect(find.text('Holandesa'), findsNWidgets(2));
    expect(find.text('Nº BR123'), findsOneWidget);
    expect(find.text('03/02/2023'), findsNWidgets(2));
    expect(find.byType(StatusChip), findsNWidgets(2));

    // Contador da lista filtrada (FR-004).
    expect(find.text('2 animais'), findsOneWidget);
  });

  testWidgets('animal list sorts alphabetically by name', (
    WidgetTester tester,
  ) async {
    final repositories = _FakeRepositories()
      ..animals = [_named('animal-1', 'zebra'), _named('animal-2', 'Abelha')];
    await pumpList(tester, repositories);

    final names = tester
        .widgetList<AnimalSummaryCard>(find.byType(AnimalSummaryCard))
        .map((card) => card.animal.name)
        .toList();
    expect(names, ['Abelha', 'zebra']);
  });

  testWidgets('animal list search filters by name ignoring case and accents', (
    WidgetTester tester,
  ) async {
    final repositories = _FakeRepositories()
      ..animals = [_named('animal-1', 'Cafuçu'), _named('animal-2', 'Mimosa')];
    await pumpList(tester, repositories);

    // Sem acento acha o nome acentuado (FR-002).
    await tester.enterText(find.byKey(const Key('animal-search')), 'cafucu');
    await tester.pumpAndSettle();
    expect(find.text('Cafuçu'), findsOneWidget);
    expect(find.text('Mimosa'), findsNothing);
    expect(find.text('1 de 2 animais'), findsOneWidget);

    // Sem resultados: mensagem do FR-007, sem ação de cadastro.
    await tester.enterText(find.byKey(const Key('animal-search')), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('Nenhum animal encontrado.'), findsOneWidget);
    expect(find.text('Cadastrar animal'), findsNothing);
    expect(find.byType(AnimalSummaryCard), findsNothing);
  });

  testWidgets('o painel filtra ao aplicar, e cada etiqueta retira o seu', (
    WidgetTester tester,
  ) async {
    final repositories = _FakeRepositories()
      ..animals = [
        _named('animal-1', 'Abelha', status: 'Lactante'),
        _named('animal-2', 'Mimosa'),
        _named('animal-3', 'Zuleica', status: 'Fim da Vida'),
        _named('animal-4', 'Pintada', status: 'Gravida'),
      ];
    await pumpList(tester, repositories);
    expect(find.text('4 animais'), findsOneWidget);
    expect(find.byTooltip('Filtros'), findsOneWidget);

    await tester.tapKey('list-filters-toggle');
    // Com uma fazenda e uma pessoa, não há o que escolher.
    expect(find.text('Fazendas'), findsNothing);
    expect(find.text('Registros de'), findsNothing);
    expect(find.text('VER 4 ANIMAIS'), findsOneWidget);

    // Cada status aparece com a sua cor, a mesma do selo do animal.
    FilterChip chip(String key) =>
        tester.widget<FilterChip>(find.byKey(Key(key)));
    final gravida = chip('filter-status-gravida');
    final fim = chip('filter-status-fim-da-vida');
    expect(gravida.avatar, isNotNull);
    expect(gravida.selectedColor, isNotNull);
    expect(gravida.selectedColor, isNot(fim.selectedColor));
    expect(gravida.side!.color, isNot(fim.side!.color));

    // Filtram pelo valor gravado, não pelo rótulo exibido.
    await tester.tapKey('filter-status-gravida');
    expect(find.text('VER 1 ANIMAL'), findsOneWidget);
    await tester.tapKey('filter-status-fim-da-vida');
    expect(find.text('VER 2 ANIMAIS'), findsOneWidget);
    expect(find.text('4 animais'), findsOneWidget, reason: 'ainda sem aplicar');

    await tester.tapKey('filter-apply');
    expect(find.text('2 de 4 animais'), findsOneWidget);
    expect(find.text('Abelha'), findsNothing);
    expect(find.text('Zuleica'), findsOneWidget);
    expect(find.byTooltip('Filtros (2 ativos)'), findsOneWidget);

    await tester.tapKey('active-filter-status-gravida');
    expect(find.text('1 de 4 animais'), findsOneWidget);
    expect(find.text('Pintada'), findsNothing);
    await tester.tapKey('active-filters-clear');
    expect(find.text('4 animais'), findsOneWidget);
  });

  testWidgets('fechar o painel sem aplicar mantém os filtros', (tester) async {
    await pumpList(tester, _FakeRepositories());
    await tester.tapKey('list-filters-toggle');
    await tester.tapKey('filter-status-gravida');
    expect(find.text('NENHUM ANIMAL'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('filter-sheet')), findsNothing);
    expect(find.text('1 animal'), findsOneWidget);

    await tester.tapKey('list-filters-toggle');
    await tester.tapKey('filter-status-gravida');
    await tester.tapKey('filter-clear');
    expect(find.text('VER 1 ANIMAL'), findsOneWidget);
  });

  group('várias fazendas', () {
    _FakeRepositories twoFarms() => _FakeRepositories()
      ..animals = [
        _named('a', 'Mimosa'),
        _named(
          'b',
          'Abelha',
          farmId: _aurora.id,
          authorships: const [Authorship(bia)],
        ),
        _named(
          'c',
          'Bela',
          farmId: _aurora.id,
          authorships: const [Authorship(ana)],
        ),
      ];
    const farms = [_farm, _aurora];

    testWidgets('a lista separa por fazenda e recolhe cada uma', (
      tester,
    ) async {
      await pumpList(tester, twoFarms(), farms);
      expect(find.text('Todas as fazendas'), findsOneWidget);
      expect(find.text('3 animais'), findsOneWidget);
      expect(textIn('farm-group-farm-test', '1 animal'), findsOneWidget);
      expect(textIn('farm-group-farm-aurora', '2 animais'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Mimosa')).dy,
        lessThan(tester.getTopLeft(find.text('Abelha')).dy),
        reason: 'as fazendas vêm em ordem, e não os animais misturados',
      );

      await tester.tapKey('farm-group-farm-aurora');
      expect(find.text('Abelha'), findsNothing);
      expect(find.text('Mimosa'), findsOneWidget);
      expect(textIn('farm-group-farm-aurora', '2 animais'), findsOneWidget);
      await tester.tapKey('farm-group-farm-aurora');
      expect(find.text('Abelha'), findsOneWidget);
    });

    testWidgets('com uma fazenda, a lista continua sem separação', (
      tester,
    ) async {
      await pumpList(tester, _FakeRepositories());
      expect(find.byKey(const Key('farm-group-farm-test')), findsNothing);
      expect(find.text('Fazenda Boa Vista'), findsOneWidget);
    });

    testWidgets('filtra por fazenda e por pessoa', (tester) async {
      await pumpList(tester, twoFarms(), farms);
      await tester.tapKey('list-filters-toggle');
      await tester.tapKey('filter-farm-farm-aurora');
      expect(find.text('VER 2 ANIMAIS'), findsOneWidget);
      expect(find.text('Ana (você)'), findsOneWidget);
      await tester.tapKey('filter-person-bia');
      await tester.tapKey('filter-apply');
      expect(find.text('Sítio Aurora'), findsWidgets);
      expect(find.text('Todas as fazendas'), findsNothing);
      expect(find.byKey(const Key('farm-group-farm-test')), findsNothing);
      expect(find.text('Abelha'), findsOneWidget);
      expect(find.text('Bela'), findsNothing);

      await tester.tapKey('active-filter-farm-farm-aurora');
      expect(find.text('Todas as fazendas'), findsOneWidget);
      expect(find.byKey(const Key('active-filter-person-bia')), findsOneWidget);
    });

    testWidgets('fazenda sem animais aparece dizendo isso', (tester) async {
      await pumpList(tester, _FakeRepositories(), farms);
      expect(
        textIn('farm-group-farm-aurora', 'Nenhum animal nesta fazenda'),
        findsOneWidget,
      );
    });

    testWidgets('o cadastro exige escolher a fazenda', (tester) async {
      final repositories = twoFarms();
      final provider = _provider(repositories, farms);
      await pumpCreate(tester, repositories, provider);
      await tester.tapKey('animal-submit');
      expect(find.text('Escolha a fazenda.'), findsOneWidget);
      expect(repositories.submittedAnimal, isNull);

      await tester.tapKey('animal-farm');
      await tester.tap(find.text('Sítio Aurora').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('animal-name')), 'Nova');
      await tester.tapKey('animal-birth-date-calendar');
      await tester.tap(find.text('15'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      final breed = find.byType(DropdownButtonFormField<String>).at(1);
      await tester.ensureVisible(breed);
      await tester.tap(breed);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Holandesa').last);
      await tester.pumpAndSettle();
      await tester.tapKey('animal-submit');
      expect(repositories.animals.last.farmId, _aurora.id);
    });

    testWidgets('o detalhe diz a fazenda', (tester) async {
      await pumpDetail(
        tester,
        _FakeRepositories(),
        _named('a', 'Mimosa', farmId: _aurora.id),
        farms,
      );
      expect(textIn('detail-farm', 'Sítio Aurora'), findsOneWidget);
    });
  });

  testWidgets('o detalhe tem duas colunas iguais e separa o calendário', (
    tester,
  ) async {
    await pumpDetail(
      tester,
      _FakeRepositories(),
      _named('a', 'Mimosa', earTag: 'BR1'),
    );
    expect(find.byKey(const Key('detail-farm')), findsNothing);
    final earTag = tester.getTopLeft(find.text('Código de orelha'));
    final breed = tester.getTopLeft(find.text('Raça'));
    final birth = tester.getTopLeft(find.text('Nascimento'));
    expect(breed.dy, earTag.dy);
    expect(birth.dx, earTag.dx);
    expect(birth.dy, greaterThan(earTag.dy));
    final data = tester.getRect(find.byKey(const Key('detail-data')));
    expect(breed.dx, closeTo(data.center.dx, 16));
    final divider = tester.getRect(
      find.byKey(const Key('detail-calendar-divider')),
    );
    expect(divider.top, greaterThanOrEqualTo(data.bottom));
    expect(
      tester.getTopLeft(find.text('Calendário')).dy,
      greaterThan(divider.bottom),
    );
  });

  testWidgets('animal list distinguishes empty and error states', (
    WidgetTester tester,
  ) async {
    // FR-011 / mock 07: estado vazio com ícone, título, texto e ação.
    await pumpList(tester, _FakeRepositories()..animals = []);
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

    // Estado de erro com ação de nova tentativa (mock 07).
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    final errorRepositories = _FakeRepositories()
      ..listFailure = const ApiClientException(
        statusCode: 503,
        message: 'Backend unavailable',
      );
    await tester.binding.setSurfaceSize(const Size(800, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final errorDependencies = _dependencies(errorRepositories);
    await errorDependencies.auth.loadInitial();
    await tester.pumpWidget(
      MaterialApp(
        theme: VetPlusTheme.light,
        home: AnimalListScreen(
          provider: _provider(errorRepositories),
          dependencies: errorDependencies,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Backend unavailable'), findsOneWidget);
    expect(find.text('Tentar novamente'), findsOneWidget);
  });

  testWidgets('animal detail shows its current response fields', (
    WidgetTester tester,
  ) async {
    final repositories = _FakeRepositories();
    await tester.pumpWidget(
      MaterialApp(
        theme: VetPlusTheme.light,
        home: AnimalDetailScreen(
          animal: _animal('animal-1'),
          provider: _provider(repositories),
          dependencies: _dependencies(repositories),
        ),
      ),
    );

    // mock 09: o nome aparece uma única vez, no topo (AppBar).
    expect(find.text('Mimosa'), findsOneWidget);
    expect(find.text('BR123'), findsOneWidget);
    expect(find.text('Animal leiteiro'), findsOneWidget);
    expect(find.text('Holandesa'), findsOneWidget);
    // FR-008: o status é exibido como selo visual no topo. O chip mostra o
    // rótulo acentuado ('Disponível'); o valor gravado ('Disponivel') é
    // preservado nos dados (FR-013) e não é renderizado.
    expect(find.text('Disponível'), findsOneWidget);
    expect(find.byType(StatusChip), findsOneWidget);
    // mock 09: idade calculada a partir do nascimento.
    expect(find.text('Idade'), findsOneWidget);
    expect(find.text('Código de orelha'), findsOneWidget);

    // O botão fica abaixo da dobra da viewport de teste (800x600) e o
    // ListView é lazy: o widget ainda não foi construído, então só o
    // scrollUntilVisible o constrói.
    await tester.scrollUntilVisible(
      find.text('VER EVENTOS'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('VER EVENTOS'));
    await tester.pumpAndSettle();
    expect(find.text('Eventos'), findsOneWidget);
    expect(find.textContaining('Mimosa'), findsOneWidget);
    expect(repositories.requestedEventAnimalId, 'animal-1');
  });

  testWidgets('animal detail computes the age from the birth date', (
    WidgetTester tester,
  ) async {
    // Animal com 2 anos e 3 meses completos: a data é derivada de hoje, então
    // o resultado não depende do dia em que a suíte roda.
    final today = _today;
    await pumpDetail(
      tester,
      _FakeRepositories(),
      _detailAnimal(birthDate: _monthsBefore(today, 27)),
    );
    expect(find.text('2 anos e 3 meses'), findsOneWidget);

    // Recém-nascido: menos de um mês completo.
    await pumpDetail(
      tester,
      _FakeRepositories(),
      _detailAnimal(
        birthDate: DateTime(today.year, today.month, today.day - 5),
      ),
    );
    expect(find.text('menos de 1 mês'), findsOneWidget);
  });

  testWidgets('animal detail omits missing ear tag and description', (
    WidgetTester tester,
  ) async {
    // Sem brinco e sem descrição: as linhas inteiras somem (FR-005).
    await pumpDetail(
      tester,
      _FakeRepositories(),
      _detailAnimal(birthDate: DateTime(2023, 2, 3)),
    );
    expect(find.text('Código de orelha'), findsNothing);
    expect(find.text('Descrição'), findsNothing);
    // As linhas sempre presentes continuam no lugar.
    expect(find.text('Raça'), findsOneWidget);
    expect(find.text('Idade'), findsOneWidget);
  });

  testWidgets('animal detail opens the events screen', (
    WidgetTester tester,
  ) async {
    final repositories = _FakeRepositories();
    await pumpDetail(
      tester,
      repositories,
      _detailAnimal(
        birthDate: DateTime(2023, 2, 3),
        earTag: 'BR123',
        description: 'Animal leiteiro',
      ),
    );

    // O botão fica abaixo da dobra da viewport de teste e o ListView é
    // lazy: só o scrollUntilVisible constrói o widget antes do tap.
    await tester.scrollUntilVisible(
      find.byKey(const Key('detail-ver-eventos')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('detail-ver-eventos')));
    await tester.pumpAndSettle();

    expect(find.byType(AnimalEventsScreen), findsOneWidget);
    expect(repositories.requestedEventAnimalId, 'animal-detail');
  });

  testWidgets('create form validates required data before submission', (
    WidgetTester tester,
  ) async {
    final repositories = _FakeRepositories();
    await tester.pumpWidget(
      MaterialApp(
        theme: VetPlusTheme.light,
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

    expect(find.text('Informe o nome (até 100 caracteres).'), findsOneWidget);
    expect(find.text('Selecione uma raça.'), findsOneWidget);
    expect(find.text('Informe a data de nascimento.'), findsOneWidget);
    expect(repositories.submittedAnimal, isNull);
  });

  testWidgets(
    'create form submits the selected breed ID and the entered data',
    (WidgetTester tester) async {
      final repositories = _FakeRepositories()..animals = [];
      final provider = _provider(repositories);
      await pumpCreate(tester, repositories, provider);

      await fillValidForm(
        tester,
        repositories,
        earTag: 'br123',
        status: 'Lactante',
      );

      expect(repositories.submittedAnimal?.breedId, _breedId);
      expect(repositories.submittedAnimal?.earTag, 'BR123');
      expect(repositories.submittedAnimal?.status, 'Lactante');
      expect(repositories.submittedAnimal?.name, 'Mimosa');
      // O pós-sucesso deixou de ser o painel inline (FR-009) e o formulário
      // não exibe mais essa mensagem.
      expect(find.text('Animal cadastrado com sucesso.'), findsNothing);
      expect(provider.animals.single.name, 'Mimosa');
      expect(
        provider.visibleAnimals.map((animal) => animal.name),
        contains('Mimosa'),
      );
    },
  );

  testWidgets('create form submits the ear tag in upper case', (
    WidgetTester tester,
  ) async {
    final repositories = _FakeRepositories()..animals = [];
    final provider = _provider(repositories);
    await pumpCreate(tester, repositories, provider);

    await fillValidForm(tester, repositories, earTag: 'br001');

    expect(repositories.submittedAnimal?.earTag, 'BR001');
  });

  testWidgets('create form accepts a birth date as old as 01/01/0001', (
    WidgetTester tester,
  ) async {
    final repositories = _FakeRepositories()..animals = [];
    await pumpCreate(tester, repositories, _provider(repositories));

    await fillValidForm(tester, repositories, typedBirth: '01010001');

    // Gravada ao meio-dia local, para caber no Timestamp em qualquer fuso.
    expect(repositories.submittedAnimal?.birthDate, DateTime(1, 1, 1, 12));
  });

  testWidgets('create form refuses a birth date before 01/01/0001', (
    WidgetTester tester,
  ) async {
    final repositories = _FakeRepositories()..animals = [];
    await pumpCreate(tester, repositories, _provider(repositories));

    await fillValidForm(tester, repositories, typedBirth: '01010000');

    expect(repositories.submittedAnimal, isNull);
    expect(
      find.textContaining('Informe uma data entre 01/01/0001'),
      findsOneWidget,
    );
  });

  testWidgets('create form rejects a name longer than 100 characters', (
    WidgetTester tester,
  ) async {
    final repositories = _FakeRepositories()..animals = [];
    final provider = _provider(repositories);
    await pumpCreate(tester, repositories, provider);

    await tester.enterText(find.byKey(const Key('animal-name')), 'a' * 101);
    await tester.ensureVisible(find.text('CADASTRAR ANIMAL'));
    await tester.tap(find.text('CADASTRAR ANIMAL'));
    await tester.pumpAndSettle();

    expect(find.textContaining('até 100'), findsOneWidget);
    expect(repositories.submittedAnimal, isNull);
    expect(provider.animals, isEmpty);
  });

  testWidgets('create form accepts a single character name', (
    WidgetTester tester,
  ) async {
    final repositories = _FakeRepositories()..animals = [];
    final provider = _provider(repositories);
    await pumpCreate(tester, repositories, provider);

    // `validateAnimalName` aceita 1-100 (diferente do usuário, 2-50).
    await fillValidForm(tester, repositories, name: 'A');

    expect(repositories.submittedAnimal?.name, 'A');
  });

  testWidgets('create form rejects a description longer than 500 characters', (
    WidgetTester tester,
  ) async {
    final repositories = _FakeRepositories()..animals = [];
    final provider = _provider(repositories);
    await pumpCreate(tester, repositories, provider);

    await tester.enterText(
      find.byKey(const Key('animal-description')),
      'a' * 501,
    );
    await tester.ensureVisible(find.text('CADASTRAR ANIMAL'));
    await tester.tap(find.text('CADASTRAR ANIMAL'));
    await tester.pumpAndSettle();

    expect(find.textContaining('até 500'), findsOneWidget);
    expect(repositories.submittedAnimal, isNull);
    expect(provider.animals, isEmpty);
  });

  testWidgets('create form resets search and status filters after saving', (
    WidgetTester tester,
  ) async {
    final repositories = _FakeRepositories()
      ..animals = [_named('animal-1', 'Mimosa', earTag: 'BR123')];
    final provider = _provider(repositories)
      ..filters = const AnimalFilters(statuses: {'Lactante'})
      ..query = 'zzz';
    await pumpListWithCreate(tester, repositories, provider);

    await fillValidForm(tester, repositories, earTag: 'br999');

    expect(provider.query, '');
    expect(provider.filters.count, 0);
    expect(
      provider.visibleAnimals.map((animal) => animal.name),
      contains('Mimosa'),
    );
  });

  testWidgets('"Novo animal" não cobre o último card nem a ação do vazio', (
    tester,
  ) async {
    final repositories = _FakeRepositories()
      ..animals = [
        for (var i = 0; i < 30; i++) _named('a$i', 'Vaca $i', earTag: 'BR$i'),
      ];
    await pumpList(tester, repositories);
    // A extensão da lista é estimada: repete até chegar ao fim real.
    for (var i = 0; i < 4; i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -3000));
      await tester.pumpAndSettle();
    }
    expect(find.text('Vaca 9'), findsOneWidget);
    expect(
      tester.getRect(find.byType(AnimalSummaryCard).last).bottom,
      lessThanOrEqualTo(
        tester.getRect(find.byKey(const Key('fab-new-animal'))).top,
      ),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await pumpList(tester, _FakeRepositories()..animals = []);
    expect(find.byKey(const Key('async-state-empty-action')), findsOneWidget);
    expect(find.byKey(const Key('fab-new-animal')), findsNothing);
  });

  testWidgets('cadastro com preenchimento pergunta antes de sair', (
    tester,
  ) async {
    final repositories = _FakeRepositories();
    await pumpListWithCreate(tester, repositories, _provider(repositories));

    await tester.enterText(find.byKey(const Key('animal-name')), 'Rascunho');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('discard-cancel')));
    await tester.pumpAndSettle();
    expect(find.text('Rascunho'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('discard-confirm')));
    await tester.pumpAndSettle();
    expect(find.byType(CreateAnimalScreen), findsNothing);
    expect(repositories.submittedAnimal, isNull);
  });

  testWidgets('cadastro sem preenchimento sai direto', (tester) async {
    final repositories = _FakeRepositories();
    await pumpListWithCreate(tester, repositories, _provider(repositories));
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(CreateAnimalScreen), findsNothing);
  });

  group('edição do animal (spec 008)', () {
    /// Abre lista → detalhe → editar.
    Future<void> openEdit(
      WidgetTester tester,
      _FakeRepositories repositories,
    ) async {
      await pumpList(tester, repositories);
      await tester.tap(find.byType(AnimalSummaryCard).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('detail-edit')));
      await tester.pumpAndSettle();
    }

    testWidgets('abre preenchida; salvar atualiza detalhe e lista', (
      tester,
    ) async {
      final repositories = _FakeRepositories()
        ..animals = [
          _named('a1', 'Mimosa', earTag: 'BR123', status: 'Inseminada'),
        ];
      await openEdit(tester, repositories);

      expect(find.text('Editar animal'), findsOneWidget);
      for (final value in [
        'Mimosa',
        'BR123',
        'Animal de teste',
        '03/02/2023',
        'Holandesa',
        'Inseminada',
      ]) {
        expect(find.text(value), findsOneWidget, reason: value);
      }

      await tester.enterText(find.byKey(const Key('animal-name')), 'Mimosa II');
      await tester.enterText(find.byKey(const Key('animal-ear-tag')), '');
      await tester.tap(find.byType(DropdownButtonFormField<String>).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Grávida').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('animal-submit')));
      await tester.pumpAndSettle();

      expect(repositories.updatedId, 'a1');
      expect(repositories.submittedAnimal!.status, 'Gravida');
      expect(repositories.submittedAnimal!.earTag, isNull);
      expect(repositories.submittedAnimal!.birthDate, DateTime(2023, 2, 3, 12));

      expect(find.byType(AnimalDetailScreen), findsOneWidget);
      expect(find.text('Mimosa II'), findsOneWidget);
      expect(find.text('Grávida'), findsOneWidget);
      expect(find.text('Código de orelha'), findsNothing);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Mimosa II'), findsOneWidget);
    });

    testWidgets('sem mudança sai direto; com mudança pergunta', (tester) async {
      await openEdit(tester, _FakeRepositories());
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(CreateAnimalScreen), findsNothing);

      await tester.tap(find.byKey(const Key('detail-edit')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('animal-name')), 'Outra');
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('discard-confirm')), findsOneWidget);
    });

    testWidgets('falha mantém o formulário e some ao reabrir', (tester) async {
      final repositories = _FakeRepositories()
        ..createFailure = const ApiClientException(
          statusCode: 500,
          message: 'Não foi possível salvar.',
        );
      await openEdit(tester, repositories);
      await tester.tap(find.byKey(const Key('animal-submit')));
      await tester.pumpAndSettle();
      expect(find.text('Não foi possível salvar.'), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('detail-edit')));
      await tester.pumpAndSettle();
      expect(find.text('Não foi possível salvar.'), findsNothing);
    });

    testWidgets('aceita status e nascimento fora do catálogo atual', (
      tester,
    ) async {
      final repositories = _FakeRepositories()
        ..animals = [
          Animal(
            id: 'a1',
            farmId: _farm.id,
            breed: _breed(),
            name: 'Antiga',
            description: '',
            birthDate: DateTime(1980, 5, 6),
            status: 'Aposentada',
          ),
        ];
      await openEdit(tester, repositories);
      expect(tester.takeException(), isNull);
      expect(find.text('06/05/1980'), findsOneWidget);
      expect(find.text('Aposentada'), findsOneWidget);
    });
  });
}
