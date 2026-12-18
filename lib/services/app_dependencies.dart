import 'package:cloud_firestore/cloud_firestore.dart';

import '../repositories/firestore_vet_plus_repository.dart';
import '../repositories/local_profile_repository.dart';
import '../repositories/vet_plus_repository.dart';

class AppDependencies {
  const AppDependencies({
    required this.users,
    required this.animals,
    required this.breeds,
    required this.events,
    this.localProfiles,
    this.animalStatuses,
  });

  factory AppDependencies.fromFirestore(FirebaseFirestore firestore) {
    final repository = FirestoreVetPlusRepository(firestore);
    return AppDependencies(
      users: repository,
      animals: repository,
      breeds: repository,
      events: repository,
      localProfiles: repository,
      animalStatuses: repository,
    );
  }

  final UserRepository users;
  final AnimalRepository animals;
  final BreedRepository breeds;
  final EventRepository events;
  final LocalProfileRepository? localProfiles;
  final AnimalStatusRepository? animalStatuses;
}
