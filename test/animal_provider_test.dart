import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/models/breed.dart';
import 'package:vet_plus/providers/animal_provider.dart';
import 'package:vet_plus/repositories/vet_plus_repository.dart';
import 'package:vet_plus/services/api_client.dart';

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

Animal _animal(String id) => Animal(
  id: id,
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
}) => Animal(
  id: id,
  breed: _breed(),
  name: name,
  earTag: earTag,
  description: 'Animal leiteiro',
  birthDate: DateTime(2023, 2, 3),
  status: status,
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
  Future<Animal> createAnimal(AnimalCreate animal) async {
    final error = createFailure;
    if (error != null) {
      throw error;
    }
    created = _animal('created-animal');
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

void main() {
  test('loads animals and reports the empty state separately', () async {
    final repositories = _FakeRepositories()..animals = [_animal('animal-1')];
    final provider = AnimalProvider(
      animals: repositories,
      breeds: repositories,
    );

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
    final provider = AnimalProvider(
      animals: repositories,
      breeds: repositories,
    );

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
    final provider = AnimalProvider(
      animals: repositories,
      breeds: repositories,
    );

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
    final provider =
        AnimalProvider(animals: repositories, breeds: repositories)
          ..query = 'mim';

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
    final provider = AnimalProvider(
      animals: repositories,
      breeds: repositories,
    );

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
    final provider = AnimalProvider(animals: repositories, breeds: repositories);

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
    final provider = AnimalProvider(animals: repositories, breeds: repositories);

    await provider.loadAnimals();
    provider.query = 'br0';

    expect(_visibleNames(provider), ['Mimosa']);
  });

  test('filters by raw status value and null means all', () async {
    final repositories = _FakeRepositories()
      ..animals = [
        _named(id: 'a', name: 'Mimosa', status: 'Disponivel'),
        _named(id: 'b', name: 'Estrela', status: 'Fim da Vida'),
      ];
    final provider = AnimalProvider(animals: repositories, breeds: repositories);

    await provider.loadAnimals();

    expect(provider.statusFilter, isNull);
    expect(_visibleNames(provider), ['Estrela', 'Mimosa']);

    provider.statusFilter = 'Disponivel';
    expect(_visibleNames(provider), ['Mimosa']);

    provider.statusFilter = 'Fim da Vida';
    expect(_visibleNames(provider), ['Estrela']);
  });

  test('combines status filter and search with logical AND', () async {
    final repositories = _FakeRepositories()
      ..animals = [
        _named(id: 'a', name: 'Mimosa', status: 'Disponivel'),
        _named(id: 'b', name: 'Mimosa Doce', status: 'Lactante'),
        _named(id: 'c', name: 'Estrela', status: 'Disponivel'),
      ];
    final provider = AnimalProvider(animals: repositories, breeds: repositories);

    await provider.loadAnimals();
    provider.statusFilter = 'Disponivel';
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
    final provider = AnimalProvider(animals: repositories, breeds: repositories);

    await provider.loadAnimals();

    expect(_visibleNames(provider), ['Abelha', 'búfalo', 'zebra']);
  });
}
