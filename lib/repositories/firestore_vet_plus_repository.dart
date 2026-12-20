import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/animal.dart';
import '../models/animal_status.dart';
import '../models/auth_state.dart';
import '../models/breed.dart';
import '../models/event.dart';
import '../models/farm.dart';
import '../models/herd.dart';
import '../models/user.dart';
import '../services/local_store_exception.dart';
import '../services/auth_service.dart';
import '../utils/farm_names.dart';
import 'farm_sync_store.dart';
import 'firestore_record_codec.dart';
import 'firestore_local_document_verifier.dart';
import 'farm_repository.dart';
import 'herd_record_codec.dart';
import 'local_profile_repository.dart';
import 'vet_plus_repository.dart';

class FirestoreVetPlusRepository
    implements
        UserRepository,
        LocalProfileRepository,
        AnimalRepository,
        BreedRepository,
        AnimalStatusRepository,
        EventRepository,
        FarmRepository {
  FirestoreVetPlusRepository(this._firestore)
    : _sync = FarmSyncStore(_firestore);

  static const _cache = GetOptions(source: Source.cache);
  final FirebaseFirestore _firestore;
  final FarmSyncStore _sync;

  CollectionReference<Map<String, dynamic>> get _profiles =>
      _firestore.collection('profiles');
  CollectionReference<Map<String, dynamic>> get _farms =>
      _firestore.collection('farms');
  CollectionReference<Map<String, dynamic>> get _breeds =>
      _firestore.collection('breeds');
  CollectionReference<Map<String, dynamic>> get _animals =>
      _firestore.collection('animals');
  CollectionReference<Map<String, dynamic>> get _statuses =>
      _firestore.collection('animal_statuses');
  CollectionReference<Map<String, dynamic>> get _events =>
      _firestore.collection('events');

  @override
  Future<UserResponse> register(
    UserRegistration registration, {
    required HashedSecret password,
    required HashedSecret recovery,
  }) async {
    final duplicate = await _readQuery(
      _profiles.where('email', isEqualTo: registration.email).limit(1),
      'profile email',
    );
    if (duplicate.docs.isNotEmpty) {
      throw const LocalStoreException('Este email já está cadastrado.');
    }

    final reference = _profiles.doc();
    final data = FirestoreRecordCodec.profileData(
      registration,
      DateTime.now(),
      password,
      recovery,
    );
    await _writeAndVerify(reference, data, 'profile');
    return _decode(
      () => FirestoreRecordCodec.userFromDocument(reference.id, data),
      'profile',
    );
  }

  @override
  Future<Farm> createFarm(FarmCreate farm, Author owner) async {
    final reference = _farms.doc();
    final data = FirestoreRecordCodec.farmData(
      farm,
      owner,
      DateTime.now(),
    );
    await _writeAndVerify(reference, data, 'farm');
    return _decode(
      () => FirestoreRecordCodec.farmFromDocument(reference.id, data),
      'farm',
    );
  }

  @override
  Future<List<Farm>> listFarms(String ownerProfileId) async {
    final snapshot = await _readQuery(
      _farms.where('owner_profile_id', isEqualTo: ownerProfileId),
      'farms',
    );
    return sortedFarms([
      for (final document in snapshot.docs)
        _decode(
          () => FirestoreRecordCodec.farmFromDocument(
            document.id,
            document.data(),
          ),
          'farm',
        ),
    ]);
  }

  @override
  Future<List<UserResponse>> listLocalProfiles() async {
    final snapshot = await _readQuery(_profiles, 'profiles');
    return snapshot.docs
        .map(
          (document) => _decode(
            () => FirestoreRecordCodec.userFromDocument(
              document.id,
              document.data(),
              hasPassword: FirestoreRecordCodec.profileHasPassword(
                document.data(),
              ),
            ),
            'profile',
          ),
        )
        .toList(growable: false);
  }

  /// Lê os segredos do documento cru do perfil (T034).
  ///
  /// `UserResponse` não transporta campos de hash, então quem precisa
  /// verificar senha ou palavra de recuperação lê aqui. Retorna `null` quando
  /// o documento não existe.
  Future<StoredCredentials?> loadStoredCredentials(String profileId) async {
    final snapshot = await _readDocument(_profiles.doc(profileId), 'profile');
    if (!snapshot.exists) {
      return null;
    }
    final data = snapshot.data()!;
    return _decode(() {
      final passwordHash = data['password_hash'];
      final recoveryHash = data['recovery_hash'];
      return StoredCredentials(
        password: passwordHash is String && passwordHash.isNotEmpty
            ? HashedSecret(
                base64Hash: passwordHash,
                base64Salt: data['password_salt'] as String,
                kdf: data['kdf'] as String,
                iterations: data['kdf_iterations'] as int,
              )
            : null,
        recovery: recoveryHash is String && recoveryHash.isNotEmpty
            ? HashedSecret(
                base64Hash: recoveryHash,
                base64Salt: data['recovery_salt'] as String,
                kdf: data['kdf'] as String,
                iterations: data['recovery_iterations'] as int,
              )
            : null,
      );
    }, 'profile credentials');
  }

  /// Grava os hashes de senha e de recuperação no documento cru do perfil
  /// (T034). Usa `update` para preservar name, email e demais campos.
  Future<void> savePasswordCredentials(
    String profileId,
    HashedSecret password,
    HashedSecret recovery,
  ) async {
    final reference = _profiles.doc(profileId);
    final write = reference.update({
      'password_hash': password.base64Hash,
      'password_salt': password.base64Salt,
      'kdf': password.kdf,
      'kdf_iterations': password.iterations,
      'recovery_hash': recovery.base64Hash,
      'recovery_salt': recovery.base64Salt,
      'recovery_iterations': recovery.iterations,
      'updated_at': Timestamp.fromDate(DateTime.now()),
    });
    await confirmLocalWrite(
      write: write,
      reference: reference,
      description: 'profile credentials',
      isApplied: (data) =>
          data['password_hash'] == password.base64Hash &&
          data['recovery_hash'] == recovery.base64Hash,
    );
  }

  /// Vincula à fazenda [farmId] todo animal e evento sem o campo `farm_id`
  /// (T034). Idempotente: documentos já vinculados ficam intocados.
  Future<void> linkUnlinkedAnimalsAndEvents(String farmId) async {
    final animals = await _readQuery(_animals, 'animals');
    final events = await _readQuery(_events, 'events');
    for (final document in [...animals.docs, ...events.docs]) {
      if (!document.data().containsKey('farm_id')) {
        await confirmLocalWrite(
          write: document.reference.update({'farm_id': farmId}),
          reference: document.reference,
          description: 'farm link',
          isApplied: (data) => data['farm_id'] == farmId,
        );
      }
    }
  }

  /// Pessoa do aparelho (primeiro documento de `profiles`).
  Future<Author> _readOwner() async {
    final profiles = await _readQuery(_profiles.limit(1), 'profiles');
    final profile = profiles.docs.firstOrNull;
    if (profile == null) {
      throw const LocalStoreException('Nenhum usuário neste dispositivo.');
    }
    return Author(
      id: profile.id,
      name: _requiredString(profile.data(), 'name', 'profile'),
    );
  }

  @override
  Future<List<Breed>> listBreeds() async {
    final snapshot = await _readQuery(_breeds, 'breeds');
    return snapshot.docs
        .map(
          (document) => _decode(
            () => FirestoreRecordCodec.breedFromDocument(
              document.id,
              document.data(),
            ),
            'breed',
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<Breed> getBreed(String identifier) async {
    final snapshot = await _readDocument(_breeds.doc(identifier), 'breed');
    if (!snapshot.exists) {
      throw const LocalStoreException(
        'A raça não foi encontrada no dispositivo.',
      );
    }
    return _decode(
      () =>
          FirestoreRecordCodec.breedFromDocument(snapshot.id, snapshot.data()!),
      'breed',
    );
  }

  @override
  Future<List<String>> listAnimalStatuses() async {
    final snapshot = await _readQuery(_statuses, 'animal statuses');
    final statuses = snapshot.docs
        .map(
          (document) => _decode(() {
            final data = document.data();
            return AnimalStatus(
              id: document.id,
              label: data['label'] as String,
              isActive: data['is_active'] as bool,
              sortOrder: data['sort_order'] as int,
            );
          }, 'animal status'),
        )
        .where((status) => status.isActive)
        .toList();
    statuses.sort(
      (first, second) => first.sortOrder.compareTo(second.sortOrder),
    );
    return List.unmodifiable(statuses.map((status) => status.label));
  }

  @override
  Future<List<Animal>> listAnimals() async {
    final owner = await _readOwner();
    final farmIds = {for (final farm in await listFarms(owner.id)) farm.id};
    final breeds = {for (final breed in await listBreeds()) breed.id: breed};
    final snapshot = await _readQuery(_animals, 'animals');
    return List.unmodifiable([
      for (final document in snapshot.docs)
        if (document.data() case final data
            when farmIds.contains(data['farm_id']))
          _decode(
            () => FirestoreRecordCodec.animalFromDocument(
              document.id,
              data,
              breeds[_requiredString(data, 'breed_id', 'animal')] ??
                  (throw const LocalStoreException(
                    'A raça não foi encontrada no dispositivo.',
                  )),
              owner,
            ),
            'animal',
          ),
    ]);
  }

  @override
  Future<Animal> getAnimal(String identifier) async {
    final snapshot = await _readDocument(_animals.doc(identifier), 'animal');
    if (!snapshot.exists) {
      throw const LocalStoreException(
        'O animal não foi encontrado no dispositivo.',
      );
    }
    final data = snapshot.data()!;
    final breed = await getBreed(_requiredString(data, 'breed_id', 'animal'));
    final owner = await _readOwner();
    return _decode(
      () => FirestoreRecordCodec.animalFromDocument(
        snapshot.id,
        data,
        breed,
        owner,
      ),
      'animal',
    );
  }

  @override
  Future<Animal> createAnimal(
    AnimalCreate animal, {
    required String farmId,
  }) async {
    final owner = await _readOwner();
    final breed = await getBreed(animal.breedId);
    final sync = await _sync.read(farmId);
    final stamps = sync.stamp(AnimalField.values, owner, DateTime.now());
    final reference = _animals.doc();
    final data = {
      ...FirestoreRecordCodec.animalData(animal),
      'field_stamps': HerdRecordCodec.stampsData(stamps),
      'farm_id': farmId,
    };
    final batch = _firestore.batch()..set(reference, data);
    _sync.addChange(batch, farmId, sync, stamps.values);
    await _commitAndVerify(batch, reference, 'animal');
    return _decode(
      () => FirestoreRecordCodec.animalFromDocument(
        reference.id,
        data,
        breed,
        owner,
      ),
      'animal',
    );
  }

  @override
  Future<Animal> updateAnimal(String id, AnimalCreate animal) async {
    final owner = await _readOwner();
    final breed = await getBreed(animal.breedId);
    final reference = _animals.doc(id);
    final document = await _readDocument(reference, 'animal');
    if (!document.exists) {
      throw const LocalStoreException(
        'O animal não foi encontrado no dispositivo.',
      );
    }
    final farmId = _requiredString(document.data()!, 'farm_id', 'animal');
    final sync = await _sync.read(farmId);
    final current = _decode(
      () => HerdRecordCodec.animalFromDocument(
        id,
        document.data()!,
        sync: sync,
        owner: owner,
      ),
      'animal',
    );
    final values = HerdRecordCodec.valuesOf(animal);
    final changed = [
      for (final field in AnimalField.values)
        if (current.values[field] != values[field]) field,
    ];
    final data = FirestoreRecordCodec.animalData(animal);
    var stampsData = HerdRecordCodec.stampsData(current.stamps);
    // Salvar sem mudar nada não conta como edição (FR-015).
    if (changed.isNotEmpty) {
      final now = DateTime.now();
      final stamps = sync.stamp(changed, owner, now);
      stampsData = HerdRecordCodec.stampsData({...current.stamps, ...stamps});
      final batch = _firestore.batch()
        // `update` preserva os campos que o formulário não edita (`farm_id`).
        ..update(reference, {
          ...data,
          if (animal.earTag == null) 'ear_tag': FieldValue.delete(),
          'field_stamps': stampsData,
        });
      if (changed.contains(AnimalField.status)) {
        final event = _events.doc();
        batch.set(
          event,
          HerdRecordCodec.eventData(
            HerdEvent(
              id: event.id,
              animalId: id,
              type: statusEventType,
              description: '',
              eventDate: now,
              createdAt: now,
              author: owner,
              statusFrom: current.values[AnimalField.status],
              statusTo: values[AnimalField.status],
            ),
            farmId,
          ),
        );
      }
      _sync.addChange(batch, farmId, sync, stamps.values);
      await _commitAndVerify(
        batch,
        reference,
        'animal',
        isApplied: (saved) =>
            saved['ear_tag'] == animal.earTag &&
            data.entries.every((entry) => saved[entry.key] == entry.value),
      );
    }
    return _decode(
      () => FirestoreRecordCodec.animalFromDocument(
        id,
        {...data, 'farm_id': farmId, 'field_stamps': stampsData},
        breed,
        owner,
      ),
      'animal',
    );
  }

  @override
  Future<List<Event>> listForAnimal(String animalId) async {
    final snapshot = await _readQuery(
      _events.where('animal_id', isEqualTo: animalId),
      'animal events',
    );
    final owner = await _readOwner();
    return snapshot.docs
        .map(
          (document) => _decode(
            () => FirestoreRecordCodec.eventFromDocument(
              document.id,
              document.data(),
              owner: owner,
            ),
            'event',
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<Map<String, List<Authorship>>> authorshipsByAnimal() async {
    final owner = await _readOwner();
    final byAnimal = <String, List<Authorship>>{};
    for (final document in (await _readQuery(_events, 'events')).docs) {
      final data = document.data();
      final animalId = _requiredString(data, 'animal_id', 'event');
      byAnimal
          .putIfAbsent(animalId, () => [])
          .add(
            Authorship(
              _decode(() => HerdRecordCodec.authorOf(data), 'event') ?? owner,
              switch (data['event_date']) {
                final Timestamp at => at.toDate(),
                _ => null,
              },
            ),
          );
    }
    return byAnimal;
  }

  @override
  Future<Event> createEvent(EventCreate event) async {
    final animal = await _readDocument(_animals.doc(event.animalId), 'animal');
    if (!animal.exists) {
      throw const LocalStoreException(
        'O animal associado não está no dispositivo.',
      );
    }

    final owner = await _readOwner();
    // O evento é sempre da fazenda do animal.
    final farmId = _requiredString(animal.data()!, 'farm_id', 'animal');
    final reference = _events.doc();
    final data = {
      ...FirestoreRecordCodec.eventData(event, DateTime.now()),
      'author_id': owner.id,
      'author_name': owner.name,
      'farm_id': farmId,
    };
    final batch = _firestore.batch()..set(reference, data);
    _sync.addChange(batch, farmId, await _sync.read(farmId));
    await _commitAndVerify(batch, reference, 'event');
    return _decode(
      () => FirestoreRecordCodec.eventFromDocument(reference.id, data),
      'event',
    );
  }

  Future<QuerySnapshot<Map<String, dynamic>>> _readQuery(
    Query<Map<String, dynamic>> query,
    String description,
  ) async {
    try {
      return await query.get(_cache);
    } on FirebaseException catch (error) {
      throw LocalStoreException(
        'Could not read local $description: ${error.message ?? error.code}',
      );
    }
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> _readDocument(
    DocumentReference<Map<String, dynamic>> reference,
    String description,
  ) async {
    try {
      return await reference.get(_cache);
    } on FirebaseException catch (error) {
      throw LocalStoreException(
        'Could not read local $description: ${error.message ?? error.code}',
      );
    }
  }

  Future<void> _writeAndVerify(
    DocumentReference<Map<String, dynamic>> reference,
    Map<String, Object?> data,
    String description,
  ) => confirmLocalWrite(
    write: reference.set(data),
    reference: reference,
    description: description,
  );

  Future<void> _commitAndVerify(
    WriteBatch batch,
    DocumentReference<Map<String, dynamic>> reference,
    String description, {
    bool Function(Map<String, dynamic> data)? isApplied,
  }) => confirmLocalWrite(
    write: batch.commit(),
    reference: reference,
    description: description,
    isApplied: isApplied,
  );

  T _decode<T>(T Function() decode, String description) {
    try {
      return decode();
    } on FormatException catch (error) {
      throw LocalStoreException('Invalid local $description: ${error.message}');
    } on TypeError catch (error) {
      throw LocalStoreException('Invalid local $description: $error');
    }
  }

  String _requiredString(
    Map<String, dynamic> data,
    String key,
    String description,
  ) {
    final value = data[key];
    if (value is String && value.isNotEmpty) {
      return value;
    }
    throw LocalStoreException('Local $description has no valid $key.');
  }
}
