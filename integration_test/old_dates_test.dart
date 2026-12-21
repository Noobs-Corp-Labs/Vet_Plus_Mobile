import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/models/event.dart';
import 'package:vet_plus/repositories/firestore_local_document_verifier.dart';
import 'package:vet_plus/repositories/firestore_record_codec.dart';

import 'support/app_robot.dart';

/// O Firestore do aparelho guarda e devolve as datas desde 01/01/0001 (spec 013).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('animal e evento de 01/01/0001 voltam com a mesma data', (
    tester,
  ) async {
    await startCleanApp(tester);
    final firestore = FirebaseFirestore.instance;
    final noon = DateTime(1, 1, 1, 12);
    final animal = firestore.doc('animals/velha');
    final event = firestore.doc('events/velho');

    await confirmLocalWrite(
      write: animal.set(
        FirestoreRecordCodec.animalData(
          AnimalCreate(
            breedId: 'holandesa',
            name: 'Velha',
            description: '',
            birthDate: noon,
            status: 'Disponivel',
            earTag: null,
          ),
        ),
      ),
      reference: animal,
      description: 'animal de 0001',
    );
    await confirmLocalWrite(
      write: event.set(
        FirestoreRecordCodec.eventData(
          EventCreate(
            animalId: 'velha',
            description: 'ok',
            eventDate: noon,
            createdAt: DateTime(2026, 12, 21),
          ),
          DateTime(2026, 12, 21),
        ),
      ),
      reference: event,
      description: 'evento de 0001',
    );

    const cache = GetOptions(source: Source.cache);
    final birth = (await animal.get(cache)).data()!['birth_date'] as Timestamp;
    final date = (await event.get(cache)).data()!['event_date'] as Timestamp;
    expect(birth.toDate(), noon);
    expect(date.toDate(), noon);
  });
}
