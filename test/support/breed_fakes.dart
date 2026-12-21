import 'package:vet_plus/models/breed.dart';
import 'package:vet_plus/repositories/breed_catalog_store.dart';

Breed testBreed(
  String id, {
  String? name,
  int version = 1,
  bool offered = true,
  BreedSource source = BreedSource.list,
  String temperament = 'Calmo',
}) => Breed(
  id: id,
  name: name ?? id,
  type: 'Taurina',
  predominantColors: const [],
  temperament: temperament,
  morphology: const {},
  production: const {},
  reproduction: const {},
  adaptation: const {},
  health: const {},
  efficiency: const {},
  version: version,
  offered: offered,
  source: source,
);

class MemoryBreedStorage implements BreedStorage {
  MemoryBreedStorage([Iterable<Breed> breeds = const [], this.version = 0])
    : stored = {for (final breed in breeds) breed.id: breed};

  final Map<String, Breed> stored;
  int version;
  int saves = 0;

  @override
  Future<int> listVersion() async => version;

  @override
  Future<List<Breed>> breeds() async => stored.values.toList();

  @override
  Future<void> save(List<Breed> writes, int listVersion) async {
    saves++;
    for (final breed in writes) {
      stored[breed.id] = breed;
    }
    version = listVersion;
  }
}
