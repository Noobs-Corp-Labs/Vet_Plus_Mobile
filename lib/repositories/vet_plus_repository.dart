import '../models/animal.dart';
import '../models/breed.dart';
import '../models/event.dart';
import '../models/user.dart';

abstract interface class UserRepository {
  Future<UserResponse> register(UserRegistration registration);
}

abstract interface class AnimalRepository {
  Future<List<Animal>> listAnimals();

  Future<Animal> getAnimal(String identifier);

  Future<Animal> createAnimal(AnimalCreate animal);
}

abstract interface class BreedRepository {
  Future<List<Breed>> listBreeds();

  Future<Breed> getBreed(String identifier);
}

abstract interface class EventRepository {
  Future<List<Event>> listForAnimal(String animalId);

  Future<Event> createEvent(EventCreate event);
}

abstract interface class AnimalStatusRepository {
  Future<List<String>> listAnimalStatuses();
}
