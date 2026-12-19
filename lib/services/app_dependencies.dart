import 'package:cloud_firestore/cloud_firestore.dart';

import '../providers/auth_provider.dart';
import '../repositories/farm_repository.dart';
import '../repositories/firestore_herd_repository.dart';
import '../repositories/firestore_vet_plus_repository.dart';
import '../repositories/local_profile_repository.dart';
import '../repositories/vet_plus_repository.dart';
import 'auth_service.dart';
import 'herd_file_gateway.dart';
import 'herd_services.dart';
import 'password_hasher.dart';
import 'session_storage.dart';

class AppDependencies {
  AppDependencies({
    required this.users,
    required this.animals,
    required this.breeds,
    required this.events,
    required this.farms,
    required this.auth,
    this.localProfiles,
    this.animalStatuses,
    this.herd,
  });

  factory AppDependencies.fromFirestore(FirebaseFirestore firestore) {
    final repository = FirestoreVetPlusRepository(firestore);
    const hasher = PasswordHasher();
    final session = FirestoreSessionStorage(firestore);
    // Liga o documento cru (hashes de senha/recuperação) e o vínculo de
    // registros ao AuthService; sem isso o login e a migração não funcionam.
    final authService = AuthService(
      users: repository,
      profiles: repository,
      farms: repository,
      session: session,
      hasher: hasher,
      loadStoredCredentials: repository.loadStoredCredentials,
      saveCredentials: repository.savePasswordCredentials,
      linkRecords: repository.linkUnlinkedAnimalsAndEvents,
    );
    final auth = SessionController(
      authService: authService,
      hasher: hasher,
      now: DateTime.now,
    );
    return AppDependencies(
      users: repository,
      animals: repository,
      breeds: repository,
      events: repository,
      farms: repository,
      localProfiles: repository,
      animalStatuses: repository,
      herd: HerdServices(
        repository: FirestoreHerdRepository(firestore),
        files: AndroidHerdFileGateway(),
      ),
      auth: auth,
    );
  }

  final UserRepository users;
  final AnimalRepository animals;
  final BreedRepository breeds;
  final EventRepository events;
  final FarmRepository farms;
  final LocalProfileRepository? localProfiles;
  final AnimalStatusRepository? animalStatuses;
  final HerdServices? herd;
  final SessionController auth;
}
