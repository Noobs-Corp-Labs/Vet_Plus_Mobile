import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/models/auth_state.dart';
import 'package:vet_plus/models/breed.dart';
import 'package:vet_plus/models/event.dart';
import 'package:vet_plus/models/user.dart';
import 'package:vet_plus/repositories/firestore_record_codec.dart';

import 'support/herd_samples.dart';

const _hashedSecret = HashedSecret(
  base64Hash: 'AAAA',
  base64Salt: 'BBBB',
  kdf: 'pbkdf2-hmac-sha256',
  iterations: 1000,
);

Breed _breed() => Breed(
  id: 'holandesa',
  name: 'Holandesa',
  type: 'Taurina',
  predominantColors: const ['Preta', 'Branco'],
  temperament: 'Calmo',
  morphology: const {'size': 'Grande'},
  production: const {'annual_average': 9750},
  reproduction: const {},
  adaptation: const {},
  health: const {},
  efficiency: const {},
);

void main() {
  test('profile serialization excludes password and maps timestamps', () {
    final createdAt = DateTime.utc(2026, 12, 17);
    final data = FirestoreRecordCodec.profileData(
      const UserRegistration(
        name: 'Ana',
        email: 'ana@example.com',
        password: 'never-store-this',
      ),
      createdAt,
      _hashedSecret,
      _hashedSecret,
    );

    expect(data, containsPair('name', 'Ana'));
    expect(data, containsPair('email', 'ana@example.com'));
    expect(data, containsPair('is_active', true));
    expect(data, containsPair('is_admin', false));
    expect(data, containsPair('created_at', Timestamp.fromDate(createdAt)));
    expect(data, isNot(contains('password')));
    // O texto puro não é gravado: o que persiste são os bytes derivados.
    expect(data, containsPair('password_hash', 'AAAA'));
    expect(data, containsPair('password_salt', 'BBBB'));
    expect(data, containsPair('kdf', 'pbkdf2-hmac-sha256'));
    expect(data, containsPair('kdf_iterations', 1000));

    final profile = FirestoreRecordCodec.userFromDocument('profile-1', data);
    expect(profile.id, 'profile-1');
    expect(profile.createdAt, createdAt.toIso8601String());
  });

  test(
    'breed data preserves nested values without duplicating document ID',
    () {
      final data = FirestoreRecordCodec.breedData(_breed());

      expect(data, isNot(contains('_id')));
      expect(data, isNot(contains('id')));
      expect(data['morphology'], {'size': 'Grande'});
      expect(data['production'], {'annual_average': 9750});
      expect(
        FirestoreRecordCodec.breedFromDocument('holandesa', data).id,
        'holandesa',
      );
    },
  );

  test('animal and event records preserve relationships and dates', () {
    final date = DateTime.utc(2026, 12, 16);
    final animalData = FirestoreRecordCodec.animalData(
      AnimalCreate(
        breedId: 'holandesa',
        name: 'Mimosa',
        description: 'Leiteira',
        birthDate: date,
        status: 'Disponivel',
      ),
    );
    expect(animalData['breed_id'], 'holandesa');
    expect(animalData['birth_date'], Timestamp.fromDate(date));
    expect(
      FirestoreRecordCodec.animalFromDocument(
        'animal-1',
        {...animalData, 'farm_id': 'f1'},
        _breed(),
        ana,
      ).breed.id,
      'holandesa',
    );

    final eventData = FirestoreRecordCodec.eventData(
      EventCreate(
        animalId: 'animal-1',
        description: 'Vacinação',
        createdAt: DateTime.utc(2026, 12, 15, 9, 30),
      ),
      date,
    );
    expect(eventData['animal_id'], 'animal-1');
    expect(eventData['event_date'], Timestamp.fromDate(date));
    expect(
      eventData['created_at'],
      DateTime.utc(2026, 12, 15, 9, 30).toIso8601String(),
    );
    expect(
      FirestoreRecordCodec.eventFromDocument('event-1', eventData).animalId,
      'animal-1',
    );
    expect(
      FirestoreRecordCodec.eventFromDocument(
        'event-1',
        eventData,
      ).createdAt,
      DateTime.utc(2026, 12, 15, 9, 30),
    );
    // Eventos gravados pela versão anterior não têm `created_at`: a leitura
    // é tolerante e devolve `null` em vez de quebrar.
    final legacyData = Map<String, Object?>.from(eventData)
      ..remove('created_at');
    expect(
      FirestoreRecordCodec.eventFromDocument('event-1', legacyData).createdAt,
      isNull,
    );
  });
}
