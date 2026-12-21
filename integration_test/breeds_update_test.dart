import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:vet_plus/models/breed.dart';
import 'package:vet_plus/models/breed_catalog.dart';
import 'package:vet_plus/repositories/breed_catalog_store.dart';
import 'package:vet_plus/repositories/firestore_vet_plus_repository.dart';

import '../test/support/breed_fakes.dart';
import 'support/app_robot.dart';

/// A lista de raças no Firestore do aparelho, que os testes de `test/` não
/// alcançam (spec 013).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('aplica a base, depois uma lista maior, e ignora a menor', (
    tester,
  ) async {
    await startCleanApp(tester);
    final firestore = FirebaseFirestore.instance;
    final repository = FirestoreVetPlusRepository(firestore);
    final store = BreedCatalogStore(FirestoreBreedStorage(firestore));

    Future<Map<String, Breed>> breeds() async => {
      for (final breed in await repository.listBreeds()) breed.id: breed,
    };

    // A lista do APK já foi aplicada na abertura: as 12 raças, todas oferecidas.
    var current = await breeds();
    expect(current.length, 12);
    expect(current.values.every((breed) => breed.offered), isTrue);
    expect(current['holandesa']!.version, 1);

    // Uma lista maior: acrescenta, atualiza a Jersey e deixa de trazer a Normando.
    final newer = BreedCatalog(
      version: 3,
      updatedAt: '2026-12-22',
      breeds: [
        for (final breed in current.values)
          if (breed.id != 'normando')
            breed.id == 'jersey'
                ? testBreed(
                    'jersey',
                    name: 'Jersey',
                    version: 2,
                    temperament: 'Atualizado',
                  )
                : breed.copyWith(),
        testBreed('raca-nova', name: 'Raça Nova'),
      ],
    );
    expect(await store.apply(newer), isTrue);

    current = await breeds();
    expect(current['raca-nova']!.offered, isTrue);
    expect(current['jersey']!.temperament, 'Atualizado');
    expect(current['jersey']!.version, 2);
    expect(current['normando']!.offered, isFalse);
    // Um animal de raça retirada continua achando a raça pelo id.
    expect((await repository.getBreed('normando')).name, 'Normando');

    // Uma lista menor ou igual não muda nada.
    final older = BreedCatalog(
      version: 2,
      updatedAt: '2026-12-21',
      breeds: [testBreed('so-esta', name: 'Só Esta')],
    );
    expect(await store.apply(older), isFalse);
    expect((await breeds()).containsKey('so-esta'), isFalse);
  });
}
