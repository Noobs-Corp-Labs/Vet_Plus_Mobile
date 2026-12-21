import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/models/breed_catalog.dart';
import 'package:vet_plus/repositories/breed_catalog_store.dart';
import 'package:vet_plus/services/breed_update/breed_update.dart';
import 'package:vet_plus/services/breed_update/http_breed_source.dart';

import 'support/breed_fakes.dart';

class _Source implements PublishedBreedSource {
  _Source(this.catalog, {this.fails = false});
  final BreedCatalog? catalog;
  final bool fails;

  @override
  Future<BreedCatalog?> latest() async {
    if (fails) throw StateError('sem rede');
    return catalog;
  }
}

BreedCatalog _catalog(int version, String id) => BreedCatalog(
  version: version,
  updatedAt: '2026-12-21',
  breeds: [testBreed(id)],
);

void main() {
  test('applies a newer published list', () async {
    final storage = MemoryBreedStorage([testBreed('a')], 1);
    await BreedUpdateController(
      source: _Source(_catalog(2, 'a2')),
      store: BreedCatalogStore(storage),
    ).check();
    expect(storage.version, 2);
    expect(storage.stored.containsKey('a2'), isTrue);
  });

  test('keeps everything when the list is not newer', () async {
    final storage = MemoryBreedStorage([testBreed('a')], 2);
    await BreedUpdateController(
      source: _Source(_catalog(2, 'x')),
      store: BreedCatalogStore(storage),
    ).check();
    expect(storage.stored.keys, ['a']);
  });

  test('stays silent when there is no list or the source fails', () async {
    final storage = MemoryBreedStorage([testBreed('a')], 1);
    final store = BreedCatalogStore(storage);
    await BreedUpdateController(source: _Source(null), store: store).check();
    await BreedUpdateController(
      source: _Source(null, fails: true),
      store: store,
    ).check();
    expect(storage.saves, 0);
  });
}
