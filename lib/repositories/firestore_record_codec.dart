import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/animal.dart';
import '../models/breed.dart';
import '../models/event.dart';
import '../models/user.dart';

class FirestoreRecordCodec {
  static Map<String, Object?> profileData(
    UserRegistration registration,
    DateTime now,
  ) => {
    'name': registration.name,
    'email': registration.email,
    'is_active': true,
    'is_admin': false,
    'created_at': Timestamp.fromDate(now),
    'updated_at': Timestamp.fromDate(now),
  };

  static UserResponse userFromDocument(String id, Map<String, dynamic> data) =>
      UserResponse(
        id: id,
        email: data['email'] as String,
        name: data['name'] as String,
        isActive: data['is_active'] as bool,
        isAdmin: data['is_admin'] as bool,
        createdAt: _dateString(data['created_at']),
        updatedAt: _dateString(data['updated_at']),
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
  );

  static Map<String, Object?> animalData(AnimalCreate animal) => {
    if (animal.earTag != null) 'ear_tag': animal.earTag,
    'breed_id': animal.breedId,
    'name': animal.name,
    'description': animal.description,
    'birth_date': Timestamp.fromDate(animal.birthDate),
    'status': animal.status ?? 'Disponivel',
  };

  static Animal animalFromDocument(
    String id,
    Map<String, dynamic> data,
    Breed breed,
  ) => Animal(
    id: id,
    earTag: data['ear_tag'] as String?,
    breed: breed,
    name: data['name'] as String,
    description: data['description'] as String,
    birthDate: _timestamp(data['birth_date']),
    status: data['status'] as String,
  );

  static Map<String, Object?> eventData(EventCreate event, DateTime now) => {
    'animal_id': event.animalId,
    'type': event.type,
    'description': event.description,
    'event_date': Timestamp.fromDate(event.eventDate ?? now),
  };

  static Event eventFromDocument(String id, Map<String, dynamic> data) => Event(
    id: id,
    animalId: data['animal_id'] as String,
    type: data['type'] as String,
    description: data['description'] as String,
    eventDate: _timestamp(data['event_date']),
  );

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
