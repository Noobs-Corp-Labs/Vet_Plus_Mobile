import '../models/animal.dart';
import '../models/auth_state.dart';
import '../models/breed.dart';
import '../models/event.dart';
import '../models/herd.dart';
import '../models/user.dart';

abstract interface class UserRepository {
  Future<UserResponse> register(
    UserRegistration registration, {
    required HashedSecret password,
    required HashedSecret recovery,
  });
}

abstract interface class AnimalRepository {
  /// De todas as fazendas do aparelho.
  Future<List<Animal>> listAnimals();

  Future<Animal> getAnimal(String identifier);

  Future<Animal> createAnimal(AnimalCreate animal, {required String farmId});

  /// Substitui os dados editáveis do animal [id].
  ///
  /// Brinco ausente em [animal] remove o brinco gravado.
  Future<Animal> updateAnimal(String id, AnimalCreate animal);
}

abstract interface class BreedRepository {
  Future<List<Breed>> listBreeds();

  Future<Breed> getBreed(String identifier);
}

abstract interface class EventRepository {
  Future<List<Event>> listForAnimal(String animalId);

  /// Quem registrou eventos, por animal.
  Future<Map<String, List<Authorship>>> authorshipsByAnimal();

  Future<Event> createEvent(EventCreate event);
}

abstract interface class AnimalStatusRepository {
  Future<List<String>> listAnimalStatuses();
}
