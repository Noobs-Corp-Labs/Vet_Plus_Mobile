import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/animal.dart';
import '../models/animal_status.dart';
import '../models/breed.dart';
import '../models/event.dart';
import '../models/user.dart';
import '../services/local_store_exception.dart';
import 'firestore_record_codec.dart';
import 'firestore_local_document_verifier.dart';
import 'local_profile_repository.dart';
import 'vet_plus_repository.dart';

class FirestoreVetPlusRepository
    implements
        UserRepository,
        LocalProfileRepository,
        AnimalRepository,
        BreedRepository,
        AnimalStatusRepository,
        EventRepository {
  FirestoreVetPlusRepository(this._firestore);

  static const _cache = GetOptions(source: Source.cache);
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _profiles =>
      _firestore.collection('profiles');
  CollectionReference<Map<String, dynamic>> get _breeds =>
      _firestore.collection('breeds');
  CollectionReference<Map<String, dynamic>> get _animals =>
      _firestore.collection('animals');
  CollectionReference<Map<String, dynamic>> get _statuses =>
      _firestore.collection('animal_statuses');
  CollectionReference<Map<String, dynamic>> get _events =>
      _firestore.collection('events');

  @override
  Future<UserResponse> register(UserRegistration registration) async {
    final duplicate = await _readQuery(
      _profiles.where('email', isEqualTo: registration.email).limit(1),
      'profile email',
    );
    if (duplicate.docs.isNotEmpty) {
      throw const LocalStoreException('Este email já está cadastrado.');
    }

    final reference = _profiles.doc();
    final data = FirestoreRecordCodec.profileData(registration, DateTime.now());
    await _writeAndVerify(reference, data, 'profile');
    return _decode(
      () => FirestoreRecordCodec.userFromDocument(reference.id, data),
      'profile',
    );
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
            ),
            'profile',
          ),
        )
        .toList(growable: false);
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
    final snapshot = await _readQuery(_animals, 'animals');
    final animals = <Animal>[];
    for (final document in snapshot.docs) {
      final data = document.data();
      final breedId = _requiredString(data, 'breed_id', 'animal');
      final breed = await getBreed(breedId);
      animals.add(
        _decode(
          () =>
              FirestoreRecordCodec.animalFromDocument(document.id, data, breed),
          'animal',
        ),
      );
    }
    return List.unmodifiable(animals);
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
    return _decode(
      () => FirestoreRecordCodec.animalFromDocument(snapshot.id, data, breed),
      'animal',
    );
  }

  @override
  Future<Animal> createAnimal(AnimalCreate animal) async {
    final breed = await getBreed(animal.breedId);
    final reference = _animals.doc();
    final data = FirestoreRecordCodec.animalData(animal);
    await _writeAndVerify(reference, data, 'animal');
    return _decode(
      () => FirestoreRecordCodec.animalFromDocument(reference.id, data, breed),
      'animal',
    );
  }

  @override
  Future<List<Event>> listForAnimal(String animalId) async {
    final snapshot = await _readQuery(
      _events.where('animal_id', isEqualTo: animalId),
      'animal events',
    );
    return snapshot.docs
        .map(
          (document) => _decode(
            () => FirestoreRecordCodec.eventFromDocument(
              document.id,
              document.data(),
            ),
            'event',
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<Event> createEvent(EventCreate event) async {
    final animal = await _readDocument(_animals.doc(event.animalId), 'animal');
    if (!animal.exists) {
      throw const LocalStoreException(
        'O animal associado não está no dispositivo.',
      );
    }

    final reference = _events.doc();
    final data = FirestoreRecordCodec.eventData(event, DateTime.now());
    await _writeAndVerify(reference, data, 'event');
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
  ) async {
    _observeWrite(reference.set(data), description);
    await verifyLocalDocumentExists(
      reference.snapshots().map((snapshot) => snapshot.exists),
      description,
    );
  }

  void _observeWrite(Future<void> write, String description) {
    unawaited(
      write.then<void>(
        (_) {},
        onError: (Object error, StackTrace stackTrace) {
          debugPrint(
            'Firestore write acknowledgement failed for $description: $error',
          );
        },
      ),
    );
  }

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
