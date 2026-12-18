import '../models/animal.dart';
import '../models/breed.dart';
import '../models/event.dart';
import '../models/user.dart';
import '../services/api_client.dart';
import 'vet_plus_repository.dart';

class HttpVetPlusRepository
    implements
        UserRepository,
        AnimalRepository,
        BreedRepository,
        EventRepository {
  const HttpVetPlusRepository(this._client);

  final ApiClient _client;

  @override
  Future<UserResponse> register(UserRegistration registration) async {
    final response = await _client.postJson('/users/', registration.toJson());
    return UserResponse.fromJson(_expectObject(response, 'user registration'));
  }

  @override
  Future<List<Animal>> listAnimals() => _list('/animals/', Animal.fromJson);

  @override
  Future<Animal> getAnimal(String identifier) async {
    final response = await _client.getJson(
      '/animals/${_pathSegment(identifier)}',
    );
    return Animal.fromJson(_expectObject(response, 'animal'));
  }

  @override
  Future<Animal> createAnimal(AnimalCreate animal) async {
    final response = await _client.postJson('/animals/', animal.toJson());
    return Animal.fromJson(_expectObject(response, 'animal'));
  }

  @override
  Future<List<Breed>> listBreeds() => _list('/breeds/', Breed.fromJson);

  @override
  Future<Breed> getBreed(String identifier) async {
    final response = await _client.getJson(
      '/breeds/${_pathSegment(identifier)}',
    );
    return Breed.fromJson(_expectObject(response, 'breed'));
  }

  @override
  Future<List<Event>> listForAnimal(String animalId) =>
      _list('/events/animal/${_pathSegment(animalId)}', Event.fromJson);

  @override
  Future<Event> createEvent(EventCreate event) async {
    final response = await _client.postJson('/events/', event.toJson());
    return Event.fromJson(_expectObject(response, 'event'));
  }

  Future<List<T>> _list<T>(
    String path,
    T Function(Map<String, dynamic>) parse,
  ) async {
    final response = await _client.getJson(path);
    final payload = _expectObject(response, 'list response');
    if (payload['count'] is! int || payload['rows'] is! List<dynamic>) {
      throw const FormatException(
        'Expected a list response with count and rows.',
      );
    }

    final rows = payload['rows'] as List<dynamic>;
    return List<T>.generate(rows.length, (index) {
      final row = rows[index];
      if (row is! Map<String, dynamic>) {
        throw FormatException('Expected a JSON object in list row $index.');
      }
      return parse(row);
    }, growable: false);
  }

  static Map<String, dynamic> _expectObject(Object? value, String context) {
    if (value is Map<String, dynamic>) {
      return value;
    }
    throw FormatException('Expected a JSON object for $context.');
  }

  static String _pathSegment(String value) => Uri.encodeComponent(value);
}
