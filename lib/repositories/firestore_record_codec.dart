import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/animal.dart';
import '../models/auth_state.dart';
import '../models/breed.dart';
import '../models/event.dart';
import '../models/farm.dart';
import '../models/herd.dart';
import '../models/user.dart';
import 'herd_record_codec.dart';

class FirestoreRecordCodec {
  static Map<String, Object?> profileData(
    UserRegistration registration,
    DateTime now,
    HashedSecret password,
    HashedSecret recovery,
  ) => {
    'name': registration.name,
    'email': registration.email,
    'is_active': true,
    'is_admin': false,
    'password_hash': password.base64Hash,
    'password_salt': password.base64Salt,
    'kdf': password.kdf,
    'kdf_iterations': password.iterations,
    'recovery_hash': recovery.base64Hash,
    'recovery_salt': recovery.base64Salt,
    'recovery_iterations': recovery.iterations,
    'created_at': Timestamp.fromDate(now),
    'updated_at': Timestamp.fromDate(now),
  };

  static UserResponse userFromDocument(
    String id,
    Map<String, dynamic> data, {
    bool hasPassword = false,
  }) => UserResponse(
    id: id,
    email: data['email'] as String,
    name: data['name'] as String,
    isActive: data['is_active'] as bool,
    isAdmin: data['is_admin'] as bool,
    createdAt: _dateString(data['created_at']),
    updatedAt: _dateString(data['updated_at']),
    hasPassword: hasPassword,
  );

  /// `true` quando o documento de perfil já possui credencial gravada.
  ///
  /// Perfis criados pela versão anterior não têm `password_hash` e precisam
  /// passar pela migração de senha (FR-015).
  static bool profileHasPassword(Map<String, dynamic> data) =>
      data.containsKey('password_hash');

  static Map<String, Object?> farmData(
    FarmCreate farm,
    Author owner,
    DateTime now,
  ) => {
    'name': farm.name,
    'description': farm.description,
    'owner_profile_id': owner.id,
    ...createdByData(owner),
    'created_at': Timestamp.fromDate(now),
    'updated_at': Timestamp.fromDate(now),
  };

  static Map<String, Object?> createdByData(Author? author) => {
    if (author != null) ...{
      'created_by_id': author.id,
      'created_by_name': author.name,
    },
  };

  static Author? createdByFromData(Map<String, Object?> data) =>
      switch ((data['created_by_id'], data['created_by_name'])) {
        (final String id, final String name) => Author(id: id, name: name),
        _ => null,
      };

  static Farm farmFromDocument(String id, Map<String, Object?> data) => Farm(
    id: id,
    name: data['name'] as String,
    description: data['description'] as String?,
    ownerProfileId: data['owner_profile_id'] as String,
    createdBy: createdByFromData(data),
  );

  static Map<String, Object?> breedData(Breed breed) => {
    'name': breed.name,
    'type': breed.type,
    'predominant_colors': breed.predominantColors,
    'temperament': breed.temperament,
    'morphology': breed.morphology,
    'production': breed.production,
    'reproduction': breed.reproduction,
    'adaptation': breed.adaptation,
    'health': breed.health,
    'efficiency': breed.efficiency,
    'version': breed.version,
    'offered': breed.offered,
    'source': breed.source.name,
  };

  static Breed breedFromDocument(String id, Map<String, dynamic> data) => Breed(
    id: id,
    name: data['name'] as String,
    type: data['type'] as String,
    predominantColors: List<String>.from(data['predominant_colors'] as List),
    temperament: data['temperament'] as String,
    morphology: _map(data['morphology']),
    production: _map(data['production']),
    reproduction: _map(data['reproduction']),
    adaptation: _map(data['adaptation']),
    health: _map(data['health']),
    efficiency: _map(data['efficiency']),
    version: data['version'] as int? ?? 1,
    offered: data['offered'] as bool? ?? true,
    source: data['source'] == 'file' ? BreedSource.file : BreedSource.list,
  );

  static Map<String, Object?> animalData(AnimalCreate animal) => {
    if (animal.earTag != null) 'ear_tag': animal.earTag,
    'breed_id': animal.breedId,
    'name': animal.name,
    'description': animal.description,
    'birth_date': Timestamp.fromDate(animal.birthDate),
    'status': animal.status ?? 'Disponivel',
  };

  /// [owner] responde pelos dados sem autoria, anteriores à 1.1.0.
  static Animal animalFromDocument(
    String id,
    Map<String, dynamic> data,
    Breed breed,
    Author owner,
  ) => Animal(
    id: id,
    farmId: data['farm_id'] as String,
    earTag: data['ear_tag'] as String?,
    breed: breed,
    name: data['name'] as String,
    description: data['description'] as String,
    birthDate: _timestamp(data['birth_date']),
    status: data['status'] as String,
    authorships: switch (data['field_stamps']) {
      final Map<Object?, Object?> stamps => [
        for (final stamp in stamps.values)
          if (HerdRecordCodec.stampFromData(stamp! as Map) case final stamp)
            Authorship(stamp.by, stamp.changedAt),
      ],
      _ => [Authorship(owner)],
    },
  );

  static Map<String, Object?> eventData(EventCreate event, DateTime now) => {
    'animal_id': event.animalId,
    'type': event.type,
    'description': event.description,
    'event_date': Timestamp.fromDate(event.eventDate ?? now),
    'created_at': event.createdAt.toIso8601String(),
  };

  /// [owner] responde pelos eventos sem autoria, anteriores à 1.1.0.
  static Event eventFromDocument(
    String id,
    Map<String, dynamic> data, {
    Author? owner,
  }) => Event(
    id: id,
    animalId: data['animal_id'] as String,
    type: data['type'] as String,
    description: data['description'] as String,
    eventDate: _timestamp(data['event_date']),
    createdAt: _optionalDateString(data['created_at']),
    author: HerdRecordCodec.authorOf(data) ?? owner,
    statusFrom: data['status_from'] as String?,
    statusTo: data['status_to'] as String?,
  );

  static DateTime? _optionalDateString(Object? value) {
    if (value == null) {
      return null;
    }
    if (value is String) {
      return DateTime.tryParse(value);
    }
    if (value is Timestamp) {
      return value.toDate();
    }
    return null;
  }

  static String? _dateString(Object? value) {
    if (value == null) {
      return null;
    }
    return _timestamp(value).toUtc().toIso8601String();
  }

  static DateTime _timestamp(Object? value) {
    if (value is Timestamp) {
      return value.toDate();
    }
    throw const FormatException('Expected a Firestore Timestamp.');
  }

  static Map<String, Object?> _map(Object? value) {
    if (value is Map) {
      return Map<String, Object?>.from(value);
    }
    throw const FormatException('Expected a Firestore map.');
  }
}
