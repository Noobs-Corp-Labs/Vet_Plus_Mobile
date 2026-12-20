import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/models/breed.dart';
import 'package:vet_plus/models/event.dart';

Map<String, dynamic> _breedJson() => {
  '_id': '507f1f77bcf86cd799439011',
  'name': 'Holandesa',
  'type': 'Taurina',
  'predominant_colors': ['Preto e branco'],
  'temperament': 'Calmo',
  'morphology': {},
  'production': {},
  'reproduction': {},
  'adaptation': {},
  'health': {},
  'efficiency': {},
};

void main() {
  group('Animal', () {
    test('parses response id, nullable ear tag, date, and nested breed', () {
      final animal = Animal.fromJson({
        '_id': 'animal-1',
        'farm_id': 'f1',
        'ear_tag': null,
        'breed': _breedJson(),
        'name': 'Mimosa',
        'description': 'Animal leiteiro',
        'birth_date': '2023-02-03',
        'status': 'Disponivel',
      });

      expect(animal.id, 'animal-1');
      expect(animal.earTag, isNull);
      expect(animal.breed, isA<Breed>());
      expect(animal.breed.name, 'Holandesa');
      expect(animal.birthDate, DateTime(2023, 2, 3));
    });

    test('serializes the create request and parses list response rows', () {
      final create = AnimalCreate(
        breedId: '507f1f77bcf86cd799439011',
        name: 'Mimosa',
        description: 'Animal leiteiro',
        birthDate: DateTime(2023, 2, 3),
      );

      expect(create.toJson(), {
        'breed_id': '507f1f77bcf86cd799439011',
        'name': 'Mimosa',
        'description': 'Animal leiteiro',
        'birth_date': '2023-02-03',
      });

      final response = {
        'count': 1,
        'rows': [
          {
            '_id': 'animal-1',
            'farm_id': 'f1',
            'ear_tag': 'BR123',
            'breed': _breedJson(),
            'name': 'Mimosa',
            'description': '',
            'birth_date': '2023-02-03',
            'status': 'Disponivel',
          },
        ],
      };
      final rows = (response['rows'] as List<dynamic>)
          .map((row) => Animal.fromJson(row as Map<String, dynamic>))
          .toList();

      expect(response['count'], 1);
      expect(rows.single.earTag, 'BR123');
      expect(rows.single.id, 'animal-1');
    });
  });

  group('Event', () {
    test('parses an event and serializes its create payload', () {
      final event = Event.fromJson({
        '_id': 'event-1',
        'animal_id': 'animal-1',
        'type': 'Nutricional',
        'description': 'Suplementação',
        'event_date': '2026-12-16T10:30:00',
      });
      final create = EventCreate(
        animalId: 'animal-1',
        type: 'Nutricional',
        description: 'Suplementação',
        eventDate: DateTime(2026, 12, 16, 10, 30),
        createdAt: DateTime(2026, 12, 16, 11, 0),
      );

      expect(event.id, 'event-1');
      expect(event.animalId, 'animal-1');
      expect(event.type, 'Nutricional');
      expect(event.eventDate, DateTime(2026, 12, 16, 10, 30));
      expect(create.toJson(), {
        'animal_id': 'animal-1',
        'type': 'Nutricional',
        'description': 'Suplementação',
        'event_date': '2026-12-16T10:30:00.000',
        'created_at': '2026-12-16T11:00:00.000',
      });
    });

    test('serializes created_at when the create payload carries it', () {
      final create = EventCreate(
        animalId: 'animal-1',
        type: 'Nutricional',
        description: 'Suplementação',
        eventDate: DateTime(2026, 12, 16, 10, 30),
        createdAt: DateTime(2026, 12, 16, 11, 0),
      );

      expect(create.toJson(), {
        'animal_id': 'animal-1',
        'type': 'Nutricional',
        'description': 'Suplementação',
        'event_date': '2026-12-16T10:30:00.000',
        'created_at': '2026-12-16T11:00:00.000',
      });
    });

    test('parses created_at from a document that has it', () {
      final event = Event.fromJson({
        '_id': 'event-1',
        'animal_id': 'animal-1',
        'type': 'Saúde',
        'description': 'Vacinação',
        'event_date': '2026-12-16T10:30:00',
        'created_at': '2026-12-16T11:00:00',
      });

      expect(event.createdAt, DateTime(2026, 12, 16, 11, 0));
    });

    test('leaves created_at null for a document without it', () {
      final event = Event.fromJson({
        '_id': 'event-2',
        'animal_id': 'animal-1',
        'type': 'Geral',
        'description': 'Evento antigo',
        'event_date': '2026-12-15T08:00:00',
      });

      expect(event.createdAt, isNull);
    });
  });
}
