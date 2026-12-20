import 'package:flutter/foundation.dart';

import 'animal.dart';
import 'farm.dart';

/// Filtros da lista de animais. Um conjunto vazio não filtra nada; as opções do
/// mesmo conjunto se somam, e os conjuntos valem juntos.
@immutable
class AnimalFilters {
  const AnimalFilters({
    this.farmIds = const {},
    this.statuses = const {},
    this.personIds = const {},
  });

  final Set<String> farmIds;

  /// Valores gravados, não os rótulos.
  final Set<String> statuses;
  final Set<String> personIds;

  int get count => farmIds.length + statuses.length + personIds.length;

  AnimalFilters copyWith({
    Set<String>? farmIds,
    Set<String>? statuses,
    Set<String>? personIds,
  }) => AnimalFilters(
    farmIds: farmIds ?? this.farmIds,
    statuses: statuses ?? this.statuses,
    personIds: personIds ?? this.personIds,
  );

  AnimalFilters toggleFarm(String id) =>
      copyWith(farmIds: _toggled(farmIds, id));

  AnimalFilters toggleStatus(String status) =>
      copyWith(statuses: _toggled(statuses, status));

  AnimalFilters togglePerson(String id) =>
      copyWith(personIds: _toggled(personIds, id));

  static Set<String> _toggled(Set<String> values, String value) =>
      values.contains(value)
      ? values.difference({value})
      : {...values, value};

  @override
  bool operator ==(Object other) =>
      other is AnimalFilters &&
      setEquals(other.farmIds, farmIds) &&
      setEquals(other.statuses, statuses) &&
      setEquals(other.personIds, personIds);

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(farmIds),
    Object.hashAllUnordered(statuses),
    Object.hashAllUnordered(personIds),
  );
}

/// Uma fazenda da lista, com os animais que passam nos filtros.
class AnimalGroup {
  const AnimalGroup(this.farm, this.animals);

  final Farm farm;

  /// Em ordem alfabética.
  final List<Animal> animals;
}
