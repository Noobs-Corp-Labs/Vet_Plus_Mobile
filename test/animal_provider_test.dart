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
    expect(provider.createError, 'Invalid breed');
  });
}
