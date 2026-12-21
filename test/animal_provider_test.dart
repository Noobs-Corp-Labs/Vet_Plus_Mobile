import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/models/animal_filters.dart';
import 'package:vet_plus/models/breed.dart';
import 'package:vet_plus/models/farm.dart';
import 'package:vet_plus/models/herd.dart';
import 'package:vet_plus/providers/animal_provider.dart';
import 'package:vet_plus/repositories/vet_plus_repository.dart';
import 'package:vet_plus/services/animal_list_preferences.dart';
import 'package:vet_plus/services/api_client.dart';
import 'package:vet_plus/services/local_store_exception.dart';

import 'support/auth_test_doubles.dart';
import 'support/herd_samples.dart';

const _f1 = Farm(id: 'f1', name: 'Boa Vista', ownerProfileId: 'p1');
const _f2 = Farm(id: 'f2', name: 'Sítio Aurora', ownerProfileId: 'p1');
const _f3 = Farm(id: 'f3', name: 'Vale', ownerProfileId: 'p1');

Breed _breed() => Breed(
  id: 'breed-1',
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

Animal _animal(String id, {String farmId = 'f1'}) => Animal(
  id: id,
  farmId: farmId,
  breed: _breed(),
  name: 'Mimosa',
  description: 'Animal leiteiro',
  birthDate: DateTime(2023, 2, 3),
  status: 'Disponivel',
);

Animal _named({
  required String id,
  required String name,
  String? earTag,
  String status = 'Disponivel',
  String farmId = 'f1',
  List<Authorship> authorships = const [],
}) => Animal(
  id: id,
  farmId: farmId,
  breed: _breed(),
  name: name,
  earTag: earTag,
  description: 'Animal leiteiro',
  birthDate: DateTime(2023, 2, 3),
  status: status,
  authorships: authorships,
);

List<String> _visibleNames(AnimalProvider provider) =>
    provider.visibleAnimals.map((animal) => animal.name).toList();

class _FakeRepositories implements AnimalRepository, BreedRepository {
  List<Animal> animals = [];
  List<Breed> breeds = [_breed()];
  Object? listFailure;
  Object? detailFailure;
  Object? createFailure;
  Animal? created;

  @override
  Future<List<Animal>> listAnimals() async {
    final error = listFailure;
    if (error != null) {
      throw error;
    }
    return animals;
  }

  @override
  Future<Animal> getAnimal(String identifier) async {
    final error = detailFailure;
    if (error != null) {
      throw error;
    }
    return animals.firstWhere((animal) => animal.id == identifier);
  }

  @override
  Future<Animal> createAnimal(
    AnimalCreate animal, {
    required String farmId,
  }) async {
    final error = createFailure;
    if (error != null) {
      throw error;
    }
    created = _animal('created-animal', farmId: farmId);
    animals = [...animals, created!];
    return created!;
  }

  @override
  Future<Animal> updateAnimal(String id, AnimalCreate animal) async {
    final updated = _named(
      id: id,
      name: animal.name,
      earTag: animal.earTag,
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
  Future<Breed> getBreed(String identifier) async => breeds.single;
}

AnimalProvider _provider(
  _FakeRepositories repositories, {
  List<Farm> farms = const [_f1],
  EventRepository? events,
  AnimalListPreferences? preferences,
}) => AnimalProvider(
  animals: repositories,
  breeds: repositories,
  events: events ?? FakeEventRepository(),
  farms: farms,
  owner: ana,
  preferences: preferences,
);

class _FakeEvents extends FakeEventRepository {
  Map<String, List<Authorship>> byAnimal = {};
  Object? failure;
  int reads = 0;

  @override
  Future<Map<String, List<Authorship>>> authorshipsByAnimal() async {
    reads++;
    if (failure case final failure?) {
      throw failure;
    }
    return byAnimal;
  }
}

class _FakePreferences implements AnimalListPreferences {
  _FakePreferences([this.hidden = const {}]);

  Set<String> hidden;
  bool fails = false;

  @override
  Future<Set<String>> readHiddenFarms() async =>
      fails ? throw const LocalStoreException('x') : hidden;

  @override
  Future<void> saveHiddenFarms(Set<String> ids) async =>
      fails ? throw const LocalStoreException('x') : hidden = ids;
}

void main() {
  test('loads animals and reports the empty state separately', () async {
    final repositories = _FakeRepositories()..animals = [_animal('animal-1')];
    final provider = _provider(repositories);

    await provider.loadAnimals();

    expect(provider.animals.single.id, 'animal-1');
    expect(provider.isLoadingAnimals, isFalse);
    expect(provider.animalError, isNull);

    repositories.animals = [];
    await provider.loadAnimals();
    expect(provider.animals, isEmpty);
    expect(provider.animalError, isNull);
  });

  test('preserves list errors and looks up a requested detail', () async {
    final repositories = _FakeRepositories()..animals = [_animal('animal-1')];
    final provider = _provider(repositories);

    expect((await provider.getAnimal('animal-1')).id, 'animal-1');

    repositories.listFailure = const ApiClientException(
      statusCode: 503,
      message: 'Backend unavailable',
    );
    await provider.loadAnimals();

    expect(provider.animalError, 'Backend unavailable');
    expect(provider.animals, isEmpty);
  });

  test('creates an animal and refreshes the list', () async {
    final repositories = _FakeRepositories();
    final provider = _provider(repositories);

    final created = await provider.createAnimal(
      AnimalCreate(
        breedId: 'breed-1',
        name: 'Mimosa',
        birthDate: DateTime(2023, 2, 3),
      ),
    );

    expect(created?.id, 'created-animal');
    expect(provider.animals.single.id, 'created-animal');
  });

  test('updates an animal, refreshes the list and keeps the filters', () async {
    final repositories = _FakeRepositories()
      ..animals = [_named(id: 'a1', name: 'Mimosa', status: 'Inseminada')];
    final provider = _provider(repositories)..query = 'mim';

    await provider.updateAnimal(
      'a1',
      AnimalCreate(
        breedId: 'breed-1',
        name: 'Mimosa',
        birthDate: DateTime(2023, 2, 3),
        status: 'Gravida',
      ),
    );

    expect(provider.animals.single.status, 'Gravida');
    expect(provider.query, 'mim');
    expect(provider.isSaving, isFalse);
  });

  test('returns an explicit create error instead of false success', () async {
    final repositories = _FakeRepositories()
      ..createFailure = const ApiClientException(
        statusCode: 400,
        message: 'Invalid breed',
      );
    final provider = _provider(repositories);

    final created = await provider.createAnimal(
      AnimalCreate(
        breedId: 'invalid',
        name: 'Mimosa',
        birthDate: DateTime(2023, 2, 3),
      ),
    );

    expect(created, isNull);
    expect(provider.saveError, 'Invalid breed');
  });

  test('searches by name substring ignoring case and accents', () async {
    final repositories = _FakeRepositories()
      ..animals = [
        _named(id: 'a', name: 'Cafuçu'),
        _named(id: 'b', name: 'Mimosa'),
      ];
    final provider = _provider(repositories);

    await provider.loadAnimals();
    provider.query = 'cafucu';

    expect(_visibleNames(provider), ['Cafuçu']);

    provider.query = 'CAFU';
    expect(_visibleNames(provider), ['Cafuçu']);

    provider.query = 'mim';
    expect(_visibleNames(provider), ['Mimosa']);
  });

  test('searches by ear tag substring ignoring case', () async {
    final repositories = _FakeRepositories()
      ..animals = [
        _named(id: 'a', name: 'Mimosa', earTag: 'BR001'),
        _named(id: 'b', name: 'Estrela', earTag: 'ABC-77'),
      ];
    final provider = _provider(repositories);

    await provider.loadAnimals();
    provider.query = 'br0';

    expect(_visibleNames(provider), ['Mimosa']);
  });

  test('filters by raw status value and none means all', () async {
    final repositories = _FakeRepositories()
      ..animals = [
        _named(id: 'a', name: 'Mimosa', status: 'Disponivel'),
        _named(id: 'b', name: 'Estrela', status: 'Fim da Vida'),
      ];
    final provider = _provider(repositories);

    await provider.loadAnimals();

    expect(provider.filters.count, 0);
    expect(_visibleNames(provider), ['Estrela', 'Mimosa']);

    provider.filters = const AnimalFilters(statuses: {'Disponivel'});
    expect(_visibleNames(provider), ['Mimosa']);

    provider.filters = const AnimalFilters(statuses: {'Fim da Vida'});
    expect(_visibleNames(provider), ['Estrela']);
  });

  test('combines status filter and search with logical AND', () async {
    final repositories = _FakeRepositories()
      ..animals = [
        _named(id: 'a', name: 'Mimosa', status: 'Disponivel'),
        _named(id: 'b', name: 'Mimosa Doce', status: 'Lactante'),
        _named(id: 'c', name: 'Estrela', status: 'Disponivel'),
      ];
    final provider = _provider(repositories);

    await provider.loadAnimals();
    provider.filters = const AnimalFilters(statuses: {'Disponivel'});
    provider.query = 'mim';

    expect(_visibleNames(provider), ['Mimosa']);
  });

  test('sorts the visible list alphabetically by name ignoring case', () async {
    final repositories = _FakeRepositories()
      ..animals = [
        _named(id: 'a', name: 'zebra'),
        _named(id: 'b', name: 'Abelha'),
        _named(id: 'c', name: 'búfalo'),
      ];
    final provider = _provider(repositories);

    await provider.loadAnimals();

    expect(_visibleNames(provider), ['Abelha', 'búfalo', 'zebra']);
  });

  group('várias fazendas (spec 012)', () {
    final animals = [
      _named(id: 'a', name: 'Mimosa'),
      _named(id: 'b', name: 'Abelha', farmId: 'f2', status: 'Lactante'),
      _named(id: 'c', name: 'Bela', farmId: 'f2'),
    ];
    List<String> groupsOf(AnimalProvider provider) => [
      for (final group in provider.groups)
        '${group.farm.id}: ${group.animals.map((a) => a.id).join(' ')}',
    ];

    test('agrupa por fazenda, em ordem, com as vazias', () async {
      final provider = _provider(
        _FakeRepositories()..animals = animals,
        farms: const [_f1, _f2, _f3],
      );
      await provider.loadAnimals();
      expect(groupsOf(provider), ['f1: a', 'f2: b c', 'f3: ']);

      provider.query = 'm';
      expect(groupsOf(provider), ['f1: a']);
    });

    test('as fazendas se somam e valem junto com o status', () async {
      final provider = _provider(
        _FakeRepositories()..animals = animals,
        farms: const [_f1, _f2, _f3],
      );
      await provider.loadAnimals();
      const draft = AnimalFilters(farmIds: {'f1', 'f2'});
      expect(provider.countWith(draft), 3);
      expect(provider.countWith(draft.toggleStatus('Lactante')), 1);
      expect(provider.filters.count, 0, reason: 'contar não aplica');

      provider.filters = draft.toggleFarm('f1');
      expect(_visibleNames(provider), ['Abelha', 'Bela']);
      expect(provider.shownFarms, [_f2]);

      provider.filters = const AnimalFilters(farmIds: {'f1', 'f2', 'f3'});
      expect(provider.filters.count, 0, reason: 'todas é nenhum filtro');
    });

    test('a escolha de fazendas volta ao abrir de novo', () async {
      final repositories = _FakeRepositories()..animals = animals;
      final preferences = _FakePreferences();
      AnimalProvider open([List<Farm> farms = const [_f1, _f2]]) =>
          _provider(repositories, farms: farms, preferences: preferences);

      final first = open();
      await first.loadAnimals();
      first.filters = const AnimalFilters(
        farmIds: {'f1'},
        statuses: {'Disponivel'},
      );
      await pumpEventQueue();
      expect(preferences.hidden, {'f2'});

      final second = open();
      await second.loadAnimals();
      expect(second.filters, const AnimalFilters(farmIds: {'f1'}));

      final withNewFarm = open(const [_f1, _f2, _f3]);
      await withNewFarm.loadAnimals();
      expect(withNewFarm.filters.farmIds, {'f1', 'f3'});
    });

    test('sem a única fazenda escolhida, mostra todas', () async {
      final preferences = _FakePreferences({'f2'});
      final provider = _provider(
        _FakeRepositories()..animals = animals,
        farms: const [_f2],
        preferences: preferences,
      );
      await provider.loadAnimals();
      expect(provider.filters.count, 0);
      expect(preferences.hidden, isEmpty);
    });

    test('uma fazenda removida sai da escolha gravada', () async {
      final preferences = _FakePreferences({'f2', 'sumiu'});
      final provider = _provider(
        _FakeRepositories()..animals = animals,
        farms: const [_f1, _f2],
        preferences: preferences,
      );
      await provider.loadAnimals();
      expect(preferences.hidden, {'f2'});
    });

    test('falha nas preferências não impede a lista', () async {
      final provider = _provider(
        _FakeRepositories()..animals = animals,
        farms: const [_f1, _f2],
        preferences: _FakePreferences()..fails = true,
      );
      await provider.loadAnimals();
      provider.filters = const AnimalFilters(farmIds: {'f1'});
      await pumpEventQueue();
      expect(provider.animalError, isNull);
      expect(_visibleNames(provider), ['Mimosa']);
    });

    test('cadastrar mostra a fazenda do animal novo', () async {
      final provider = _provider(
        _FakeRepositories()..animals = animals,
        farms: const [_f1, _f2, _f3],
      );
      await provider.loadAnimals();
      provider.filters = const AnimalFilters(
        farmIds: {'f1'},
        statuses: {'Lactante'},
      );
      await provider.createAnimal(
        AnimalCreate(
          breedId: 'breed-1',
          name: 'Nova',
          birthDate: DateTime(2023, 2, 3),
        ),
        farmId: 'f2',
      );
      expect(provider.filters, const AnimalFilters(farmIds: {'f1', 'f2'}));
    });

    test('registros de uma pessoa: por campo ou por evento', () async {
      final events = _FakeEvents()
        ..byAnimal = {
          'a': [Authorship(bia, DateTime(2026, 12, 5))],
        };
      final provider = _provider(
        _FakeRepositories()
          ..animals = [
            _named(
              id: 'a',
              name: 'Mimosa',
              authorships: const [Authorship(ana)],
            ),
            _named(
              id: 'b',
              name: 'Abelha',
              authorships: [
                Authorship(
                  const Author(id: 'bia', name: 'Bianca'),
                  DateTime(2026, 12, 9),
                ),
              ],
            ),
            _named(id: 'c', name: 'Cora', authorships: const [Authorship(ana)]),
          ],
        events: events,
      );
      await provider.loadAnimals();
      expect(events.reads, 0, reason: 'só lê os eventos ao usar o filtro');

      await provider.loadPeople();
      await provider.loadPeople();
      expect(events.reads, 1);
      expect(provider.people.map((person) => person.name), [
        'Ana',
        'Bianca',
      ], reason: 'a mesma pessoa aparece uma vez, com o nome mais recente');

      provider.filters = const AnimalFilters(personIds: {'bia'});
      expect(_visibleNames(provider), ['Abelha', 'Mimosa']);

      events.byAnimal = {};
      await provider.refreshPeople();
      expect(_visibleNames(provider), ['Abelha']);
    });

    test('falha ao reunir as pessoas permite tentar de novo', () async {
      final events = _FakeEvents()..failure = const LocalStoreException('Não.');
      final provider = _provider(_FakeRepositories(), events: events);
      await provider.loadPeople();
      expect(provider.peopleError, 'Não.');
      events.failure = null;
      await provider.loadPeople();
      expect(provider.peopleError, isNull);
    });
  });
}
