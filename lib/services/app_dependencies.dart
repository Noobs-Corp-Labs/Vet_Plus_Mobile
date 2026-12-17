import '../repositories/http_vet_plus_repository.dart';
import '../repositories/vet_plus_repository.dart';
import 'api_client.dart';

class AppDependencies {
  const AppDependencies({
    required this.users,
    required this.animals,
    required this.breeds,
    required this.events,
  });

  factory AppDependencies.fromEnvironment() {
    final repository = HttpVetPlusRepository(ApiClient.fromEnvironment());
    return AppDependencies(
      users: repository,
      animals: repository,
      breeds: repository,
      events: repository,
    );
  }

  final UserRepository users;
  final AnimalRepository animals;
  final BreedRepository breeds;
  final EventRepository events;
}
