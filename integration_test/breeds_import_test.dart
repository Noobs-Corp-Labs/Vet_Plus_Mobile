import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:vet_plus/models/breed.dart';
import 'package:vet_plus/models/herd.dart';
import 'package:vet_plus/models/breed_catalog.dart';
import 'package:vet_plus/repositories/breed_catalog_store.dart';
import 'package:vet_plus/repositories/firestore_herd_repository.dart';
import 'package:vet_plus/repositories/firestore_local_document_verifier.dart';
import 'package:vet_plus/repositories/firestore_vet_plus_repository.dart';
import 'package:vet_plus/services/herd_merge.dart';

import '../test/support/breed_fakes.dart';
import '../test/support/herd_samples.dart';
import 'support/app_robot.dart';

/// A importação de um arquivo com raça nova no Firestore do aparelho (spec 013).
/// Fica em um arquivo à parte: o Firestore só pode ser limpo antes do primeiro
/// uso em cada execução.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('importa raça nova do arquivo e a lista a assume sem duplicar', (
    tester,
  ) async {
    await startCleanApp(tester);
    final firestore = FirebaseFirestore.instance;
    final repository = FirestoreVetPlusRepository(firestore);
    final herds = FirestoreHerdRepository(firestore);
    final store = BreedCatalogStore(FirestoreBreedStorage(firestore));
    await confirmLocalWrite(
      write: firestore.doc('profiles/p1').set({
        'email': 'ana@example.com',
        'name': 'Ana',
        'is_active': true,
        'is_admin': false,
      }),
      reference: firestore.doc('profiles/p1'),
      description: 'profile',
    );

    // O arquivo traz uma raça nova e uma versão maior da Jersey.
    final jersey = (await repository.getBreed('jersey')).copyWith(version: 2);
    final device = FakeDevice('rx', bia)
      ..create('serena', DateTime(2026, 12, 5))
      ..edit(
        'serena',
        AnimalField.breedId,
        'raca-de-arquivo',
        DateTime(2026, 12, 6),
      )
      ..breeds = [
        testBreed('raca-de-arquivo', name: 'Raça de Arquivo', version: 4),
        jersey,
      ];
    final file = device.snapshot;
    final plan = mergeHerds(
      local: await herds.readSnapshot(file.farm.id),
      file: file,
      deviceBreeds: await repository.listBreeds(),
    );
    expect(plan.breedChanges.added.single.id, 'raca-de-arquivo');
    expect(plan.breedChanges.updated.single.id, 'jersey');
    await herds.applyImport(plan, const {});

    Future<Map<String, Breed>> breeds() async => {
      for (final breed in await repository.listBreeds()) breed.id: breed,
    };
    var current = await breeds();
    expect(current['raca-de-arquivo']!.source, BreedSource.file);
    expect(current['raca-de-arquivo']!.offered, isTrue);
    expect(current['jersey']!.version, 2);
    expect(current['jersey']!.source, BreedSource.list);
    expect(
      (await repository.listAnimals()).single.breed.name,
      'Raça de Arquivo',
    );

    // Uma lista que não a traz não retira a raça de arquivo.
    BreedCatalog catalog(int version, Iterable<Breed> items) => BreedCatalog(
      version: version,
      updatedAt: '2026-12-22',
      breeds: [...items],
    );
    final base = current.values.where(
      (breed) => breed.source == BreedSource.list,
    );
    expect(await store.apply(catalog(2, base)), isTrue);
    current = await breeds();
    expect(current['raca-de-arquivo']!.offered, isTrue);

    // Quando a lista a traz, ela passa a ser da lista, sem duplicar.
    expect(
      await store.apply(
        catalog(3, [
          ...base,
          testBreed('raca-de-arquivo', name: 'Raça de Arquivo', version: 4),
        ]),
      ),
      isTrue,
    );
    current = await breeds();
    expect(current['raca-de-arquivo']!.source, BreedSource.list);
    expect(
      current.values.where((breed) => breed.name == 'Raça de Arquivo'),
      hasLength(1),
    );

    // E, agora sendo da lista, uma lista seguinte sem ela a retira.
    expect(await store.apply(catalog(4, base)), isTrue);
    expect((await breeds())['raca-de-arquivo']!.offered, isFalse);
  });
}
