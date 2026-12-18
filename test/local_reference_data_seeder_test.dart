import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/models/animal_status.dart';
import 'package:vet_plus/repositories/local_reference_data_seeder.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'decodes all approved breed records and preserves source fields',
    () async {
      final source = await rootBundle.loadString('assets/data/breeds.json');
      final expected = jsonDecode(source) as List<dynamic>;

      final breeds = LocalReferenceDataSeeder.decodeBreeds(source);

      expect(breeds.map((breed) => breed.id), ['holandesa', 'jersey']);
      expect(breeds.map((breed) => breed.toJson()).toList(), expected);
    },
  );

  test(
    'rejects missing required fields, duplicate IDs, and empty IDs',
    () async {
      final source = await rootBundle.loadString('assets/data/breeds.json');
      final records = jsonDecode(source) as List<dynamic>;
      final first = Map<String, dynamic>.from(records.first as Map);

      final missingName = Map<String, dynamic>.from(first)..remove('name');
      expect(
        () => LocalReferenceDataSeeder.decodeBreeds(jsonEncode([missingName])),
        throwsFormatException,
      );
      expect(
        () => LocalReferenceDataSeeder.decodeBreeds(jsonEncode([first, first])),
        throwsFormatException,
      );

      final emptyId = Map<String, dynamic>.from(first)..['_id'] = '';
      expect(
        () => LocalReferenceDataSeeder.decodeBreeds(jsonEncode([emptyId])),
        throwsFormatException,
      );
    },
  );

  test('decodes exactly the ordered active animal statuses', () async {
    final source = await rootBundle.loadString(
      'assets/data/animal_statuses.json',
    );
    final statuses = LocalReferenceDataSeeder.decodeAnimalStatuses(source);

    expect(statuses, everyElement(isA<AnimalStatus>()));
    expect(statuses.map((status) => status.id), [
      'Disponivel',
      'Lactante',
      'Gravida',
      'Inseminada',
      'Fim da Vida',
    ]);
    expect(
      statuses.map((status) => status.label),
      statuses.map((status) => status.id),
    );
    expect(statuses.map((status) => status.isActive), everyElement(isTrue));
    expect(statuses.map((status) => status.sortOrder), [0, 1, 2, 3, 4]);
  });
}
