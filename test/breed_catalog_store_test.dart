import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/models/breed_catalog.dart';
import 'package:vet_plus/repositories/breed_catalog_store.dart';

import 'support/breed_fakes.dart';

BreedCatalog _catalog(int version, List<String> ids) => BreedCatalog(
  version: version,
  updatedAt: '2026-12-21',
  breeds: [for (final id in ids) testBreed(id)],
);

void main() {
  test('applies a newer list and records its version', () async {
    final storage = MemoryBreedStorage();
    final applied = await BreedCatalogStore(storage).apply(_catalog(2, ['a']));
    expect(applied, isTrue);
    expect(storage.version, 2);
    expect(storage.stored.keys, ['a']);
  });

  test('ignores a list that is not newer', () async {
    final storage = MemoryBreedStorage([testBreed('a')], 3);
    final store = BreedCatalogStore(storage);
    expect(await store.apply(_catalog(3, ['b'])), isFalse);
    expect(await store.apply(_catalog(2, ['b'])), isFalse);
    expect(storage.saves, 0);
    expect(storage.stored.keys, ['a']);
  });

  test('a newer list retires what it dropped', () async {
    final storage = MemoryBreedStorage([testBreed('a'), testBreed('b')], 1);
    await BreedCatalogStore(storage).apply(_catalog(2, ['a']));
    expect(storage.stored['b']!.offered, isFalse);
    expect(storage.stored['a']!.offered, isTrue);
  });
}
