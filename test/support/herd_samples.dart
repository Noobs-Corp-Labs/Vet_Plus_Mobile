import 'package:vet_plus/models/breed.dart';
import 'package:vet_plus/models/herd.dart';

const ana = Author(id: 'ana', name: 'Ana');
const bia = Author(id: 'bia', name: 'Bia');
const farm = HerdFarm(id: 'fazenda1', name: 'Fazenda Boa Vista');
const outraFazenda = HerdFarm(id: 'fazenda2', name: 'Sítio Aurora');

/// Uma cópia do app em memória, para simular trocas entre aparelhos.
class FakeDevice {
  FakeDevice(this.replica, this.person, {this.home = farm});

  String replica;
  final HerdFarm home;
  final Author person;
  SeenNumbers known = SeenNumbers.empty;
  Map<String, HerdAnimal> animals = {};
  Map<String, HerdEvent> events = {};

  /// Raças que o arquivo leva, como na exportação.
  List<Breed> breeds = const [];

  FieldStamp _stamp(DateTime at) {
    final stamp = FieldStamp(
      replica: replica,
      number: known.maxOf(replica) + 1,
      at: at.millisecondsSinceEpoch,
      by: person,
    );
    known = known.withStamps([stamp]);
    return stamp;
  }

  void create(String id, DateTime at, {String? earTag}) {
    animals[id] = HerdAnimal(
      id: id,
      values: {
        ...sampleValues,
        AnimalField.name: id,
        AnimalField.earTag: earTag,
      },
      stamps: {for (final field in AnimalField.values) field: _stamp(at)},
    );
  }

  void edit(String id, AnimalField field, String? value, DateTime at) {
    final animal = animals[id]!;
    animals[id] = HerdAnimal(
      id: id,
      values: {...animal.values, field: value},
      stamps: {...animal.stamps, field: _stamp(at)},
    );
  }

  void addEvent(String id, String animalId, DateTime at, {DateTime? date}) {
    events[id] = HerdEvent(
      id: id,
      animalId: animalId,
      type: 'Geral',
      description: 'Evento $id',
      eventDate: date ?? at,
      createdAt: at,
      author: person,
    );
  }

  HerdSnapshot get snapshot => HerdSnapshot(
    farm: home,
    known: known,
    animals: animals.values.toList(),
    events: events.values.toList(),
    breeds: breeds,
  );

  Map<AnimalField, String?> valuesOf(String id) => animals[id]!.values;
}

const sampleValues = <AnimalField, String?>{
  AnimalField.name: 'Estrela',
  AnimalField.status: 'Disponivel',
  AnimalField.earTag: 'BR-001',
  AnimalField.breedId: 'holandesa',
  AnimalField.birthDate: '2021-03-14',
  AnimalField.description: '',
};
