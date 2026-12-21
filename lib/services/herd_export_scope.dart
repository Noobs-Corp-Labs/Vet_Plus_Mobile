import '../models/herd.dart';

/// Recorta [herd] para um arquivo parcial (`contracts/merge.md` da spec 009).
///
/// O animal incluído vai sempre inteiro, para poder ser criado em um aparelho
/// que ainda não o tem.
HerdSnapshot selectScope(HerdSnapshot herd, ExportScope scope) {
  bool chosen(String animalId) => scope.animalIds?.contains(animalId) ?? true;

  final events = herd.events
      .where(
        (event) =>
            chosen(event.animalId) &&
            (!scope.hasPeriod ||
                scope.includesDay(event.eventDate) ||
                scope.includesDay(event.createdAt)),
      )
      .toList(growable: false);
  final withEvents = {for (final event in events) event.animalId};
  final animals = herd.animals
      .where(
        (animal) =>
            chosen(animal.id) &&
            (!scope.hasPeriod ||
                withEvents.contains(animal.id) ||
                animal.stamps.values.any(
                  (stamp) => scope.includesDay(stamp.changedAt),
                )),
      )
      .toList(growable: false);

  final used = {
    for (final animal in animals) animal.values[AnimalField.breedId],
  };
  return HerdSnapshot(
    farm: herd.farm,
    known: herd.known,
    animals: animals,
    events: events,
    scope: scope,
    breeds: [
      for (final breed in herd.breeds)
        if (used.contains(breed.id)) breed,
    ],
  );
}
