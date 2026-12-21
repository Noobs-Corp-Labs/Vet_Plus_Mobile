import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/models/animal_status.dart';
import 'package:vet_plus/repositories/local_reference_data_seeder.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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
