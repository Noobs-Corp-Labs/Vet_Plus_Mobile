import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../providers/animal_provider.dart';
import '../providers/app_update_controller.dart';
import '../providers/appearance_controller.dart';
import '../providers/auth_provider.dart';
import '../repositories/breed_catalog_store.dart';
import '../repositories/farm_repository.dart';
import '../repositories/firestore_herd_repository.dart';
import '../repositories/firestore_vet_plus_repository.dart';
import '../repositories/local_profile_repository.dart';
import '../repositories/vet_plus_repository.dart';
import '../utils/app_info.dart';
import 'android_system_theme.dart';
import 'animal_list_preferences.dart';
import 'app_update/android_app_installer.dart';
import 'app_update/firestore_update_preferences.dart';
import 'app_update/http_update_source.dart';
import 'auth_service.dart';
import 'breed_update/breed_update.dart';
import 'breed_update/http_breed_source.dart';
import 'firestore_theme_preferences.dart';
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
    required this.appearance,
    this.localProfiles,
    this.animalStatuses,
    this.herd,
    this.update,
    this.breedUpdate,
    this.listPreferences,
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
      appearance: AppearanceController(
        preferences: FirestoreThemePreferences(firestore),
        system: AndroidSystemTheme(),
      ),
      update: _update(firestore),
      breedUpdate: _breedUpdate(firestore),
      listPreferences: FirestoreAnimalListPreferences(firestore),
    );
  }

  static const _updateUrl = String.fromEnvironment('VET_PLUS_UPDATE_URL');
  static const _officialUpdateUrl =
      'https://noobs-corp-labs.github.io/Vet_Plus_Mobile/version.json';

  /// O "Vet Plus Dev" só procura atualização com um endereço próprio, porque a
  /// versão oficial instalaria outro app (spec 010, research D10).
  static AppUpdateController? _update(FirebaseFirestore firestore) {
    if (!kReleaseMode && _updateUrl.isEmpty) return null;
    final installer = AndroidAppInstaller();
    return AppUpdateController(
      source: HttpPublishedVersionSource(
        Uri.parse(_updateUrl.isEmpty ? _officialUpdateUrl : _updateUrl),
        officialOnly: kReleaseMode,
      ),
      downloader: HttpUpdateDownloader(
        installer.folder,
        officialOnly: kReleaseMode,
      ),
      installer: installer,
      preferences: FirestoreUpdatePreferences(firestore),
      installedVersion: appVersion,
    );
  }

  static const _breedsUrl = String.fromEnvironment('VET_PLUS_BREEDS_URL');
  static const _officialBreedsUrl =
      'https://noobs-corp-labs.github.io/Vet_Plus_Mobile/breeds.json';

  /// O "Vet Plus Dev" também só procura a lista com um endereço próprio.
  static BreedUpdateController? _breedUpdate(FirebaseFirestore firestore) {
    if (!kReleaseMode && _breedsUrl.isEmpty) return null;
    return BreedUpdateController(
      source: HttpBreedSource(
        Uri.parse(_breedsUrl.isEmpty ? _officialBreedsUrl : _breedsUrl),
        officialOnly: kReleaseMode,
      ),
      store: BreedCatalogStore(FirestoreBreedStorage(firestore)),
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
  final AnimalListPreferences? listPreferences;

  /// `null` quando este build não procura atualização.
  final AppUpdateController? update;

  /// `null` quando este build não procura a lista de raças.
  final BreedUpdateController? breedUpdate;
  final SessionController auth;
  final AppearanceController appearance;

  /// Para uma nova lista de animais, com as fazendas que o aparelho tem agora.
  AnimalProvider createAnimalProvider() => AnimalProvider(
    animals: animals,
    breeds: breeds,
    events: events,
    farms: auth.farms,
    owner: auth.owner,
    preferences: listPreferences,
  );
}
