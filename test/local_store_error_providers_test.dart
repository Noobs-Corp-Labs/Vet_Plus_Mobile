import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/models/breed.dart';
import 'package:vet_plus/models/event.dart';
import 'package:vet_plus/models/user.dart';
import 'package:vet_plus/providers/animal_provider.dart';
import 'package:vet_plus/providers/event_provider.dart';
import 'package:vet_plus/providers/user_registration_provider.dart';
import 'package:vet_plus/repositories/vet_plus_repository.dart';
import 'package:vet_plus/services/local_store_exception.dart';

const _localFailure = LocalStoreException('Local cache unavailable');

class _FailingRepositories
    implements
        UserRepository,
        AnimalRepository,
        BreedRepository,
        EventRepository {
  @override
  Future<UserResponse> register(UserRegistration registration) async =>
      throw _localFailure;

  @override
  Future<List<Animal>> listAnimals() async => throw _localFailure;

  @override
  Future<Animal> getAnimal(String identifier) async => throw _localFailure;

  @override
  Future<Animal> createAnimal(AnimalCreate animal) async => throw _localFailure;

  @override
  Future<List<Breed>> listBreeds() async => throw _localFailure;

  @override
  Future<Breed> getBreed(String identifier) async => throw _localFailure;

  @override
  Future<List<Event>> listForAnimal(String animalId) async =>
      throw _localFailure;

  @override
  Future<Event> createEvent(EventCreate event) async => throw _localFailure;
}

void main() {
  test('animal list, breed, and create failures remain explicit', () async {
    final repositories = _FailingRepositories();
    final provider = AnimalProvider(
      animals: repositories,
      breeds: repositories,
    );

    await provider.loadAnimals();
    expect(provider.animalError, _localFailure.message);
    expect(provider.isLoadingAnimals, isFalse);

    await provider.loadBreeds();
    expect(provider.breedError, _localFailure.message);
    expect(provider.isLoadingBreeds, isFalse);

    await provider.createAnimal(
      AnimalCreate(
        breedId: 'breed-1',
        name: 'Mimosa',
        birthDate: DateTime(2023),
      ),
    );
    expect(provider.createError, _localFailure.message);
    expect(provider.isCreating, isFalse);
  });

  test('event list and create failures remain explicit', () async {
    final provider = EventProvider(_FailingRepositories());

    await provider.loadForAnimal('animal-1');
    expect(provider.error, _localFailure.message);
    expect(provider.isLoading, isFalse);

    await provider.createEvent(
      const EventCreate(animalId: 'animal-1', description: 'Consulta'),
    );
    expect(provider.createError, _localFailure.message);
    expect(provider.isCreating, isFalse);
  });

  test('local registration failure never reports success', () async {
    final provider = UserRegistrationProvider(_FailingRepositories());

    await provider.register(
      name: 'Ana Silva',
      email: 'ana@example.com',
      password: 'passphrase',
    );

    expect(provider.isSuccess, isFalse);
    expect(provider.errorMessage, _localFailure.message);
    expect(provider.isSubmitting, isFalse);
  });
}
