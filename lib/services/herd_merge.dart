import '../models/breed.dart';
import '../models/breed_catalog.dart';
import '../models/herd.dart';
import '../models/merge_plan.dart';

/// Tolerância para relógios levemente adiantados.
const _futureTolerance = Duration(hours: 24);

/// Compara o aparelho com um arquivo, campo a campo.
///
/// [local] é a fazenda do arquivo neste aparelho; `null` se ele não a tem.
/// Função pura; regras em `contracts/merge.md` da spec 009.
MergePlan mergeHerds({
  required HerdSnapshot? local,
  required HerdSnapshot file,
  List<Breed> deviceBreeds = const [],
}) {
  assert(local == null || local.farm.id == file.farm.id, 'Outra fazenda.');
  final localAnimals = {
    for (final animal in local?.animals ?? const <HerdAnimal>[])
      animal.id: animal,
  };
  final localEvents = {
    for (final event in local?.events ?? const <HerdEvent>[]) event.id,
  };
  final localKnown = local?.known ?? SeenNumbers.empty;

  final newAnimals = <HerdAnimal>[];
  final changes = <AnimalChange>[];
  final restamped = <HerdAnimal>[];
  for (final animal in file.animals) {
    final current = localAnimals[animal.id];
    if (current == null) {
      newAnimals.add(animal);
      continue;
    }
    final diffs = [
      for (final field in AnimalField.values)
        if (current.values[field] != animal.values[field])
          _diff(field, current, animal, localKnown, file.known),
    ];
    if (diffs.any((diff) => diff.outcome != FieldOutcome.keepLocal)) {
      changes.add(AnimalChange(local: current, file: animal, diffs: diffs));
    } else {
      final combined = _combine(
        current,
        animal,
        (_) => false,
        localKnown,
        file.known,
      );
      if (AnimalField.values.any(
        (field) => !combined.stamps[field]!.sameChange(current.stamps[field]!),
      )) {
        restamped.add(combined);
      }
    }
  }

  final fileStamps = file.animals.expand((animal) => animal.stamps.values);
  return MergePlan(
    target: local == null ? MergeTarget.newFarm : MergeTarget.sameHerd,
    file: file,
    local: local,
    newAnimals: newAnimals,
    changes: changes,
    restamped: restamped,
    newEvents: [
      for (final event in file.events)
        if (!localEvents.contains(event.id)) event,
    ],
    // Um arquivo parcial só comprova o que está nele: o resto ainda precisa
    // ser reconhecido como novidade depois (FR-036).
    known: file.isPartial
        ? localKnown.withStamps(fileStamps)
        : localKnown.union(file.known),
    hasFutureDates: _hasFutureDates(file, fileStamps),
    repeatedEarTags: _repeatedEarTags(localAnimals, newAnimals, changes),
    breedChanges: BreedMerge.apply(
      deviceBreeds,
      file.breeds,
      source: BreedSource.file,
      retireMissing: false,
    ),
  );
}

/// Aplica as escolhas da pessoa e numera as resoluções para a cópia [replica].
HerdImport resolveMerge(
  MergePlan plan, {
  required ConflictChoices choices,
  required String replica,
  required DateTime now,
}) {
  var next = plan.known.maxOf(replica) + 1;
  final resolutions = <FieldStamp>[];
  final updated = <HerdAnimal>[...plan.restamped];
  for (final change in plan.changes) {
    final conflicts = {for (final diff in change.conflicts) diff.field};
    final takesFile = {
      for (final diff in change.diffs)
        diff.field: conflicts.contains(diff.field)
            ? choices[(change.id, diff.field)] ?? diff.takesFileByDefault
            : diff.takesFileByDefault,
    };
    final merged = _combine(
      change.local,
      change.file,
      (field) => takesFile[field] ?? false,
      plan.local!.known,
      plan.file.known,
    );
    final stamps = Map.of(merged.stamps);
    for (final field in conflicts) {
      final chosen = stamps[field]!;
      final stamp = FieldStamp(
        replica: replica,
        number: next++,
        at: chosen.at,
        by: chosen.by,
        resolvedAt: now.millisecondsSinceEpoch,
      );
      stamps[field] = stamp;
      resolutions.add(stamp);
    }
    updated.add(
      HerdAnimal(id: merged.id, values: merged.values, stamps: stamps),
    );
  }
  return HerdImport(
    plan: plan,
    updatedAnimals: updated,
    known: plan.known.withStamps(resolutions),
  );
}

FieldDiff _diff(
  AnimalField field,
  HerdAnimal local,
  HerdAnimal file,
  SeenNumbers localKnown,
  SeenNumbers fileKnown,
) {
  final localStamp = local.stamps[field]!;
  final fileStamp = file.stamps[field]!;
  final localSawFile = localKnown.sees(fileStamp);
  final fileSawLocal = fileKnown.sees(localStamp);
  return FieldDiff(
    field: field,
    localValue: local.values[field],
    fileValue: file.values[field],
    localStamp: localStamp,
    fileStamp: fileStamp,
    outcome: switch ((localSawFile, fileSawLocal)) {
      (true, false) => FieldOutcome.keepLocal,
      (false, true) => FieldOutcome.takeFile,
      // (true, true) não deveria acontecer; perguntar é melhor que escolher
      // em silêncio.
      _ => FieldOutcome.conflict,
    },
  );
}

/// Com valores iguais, fica o carimbo de quem já tinha visto o outro; se
/// ninguém viu, o mais recente.
bool _preferFileStamp(
  FieldStamp local,
  FieldStamp file,
  SeenNumbers localKnown,
  SeenNumbers fileKnown,
) {
  if (local.sameChange(file)) {
    return false;
  }
  final localSawFile = localKnown.sees(file);
  final fileSawLocal = fileKnown.sees(local);
  return localSawFile == fileSawLocal
      ? file.compareRecency(local) > 0
      : fileSawLocal;
}

HerdAnimal _combine(
  HerdAnimal local,
  HerdAnimal file,
  bool Function(AnimalField field) takesFile,
  SeenNumbers localKnown,
  SeenNumbers fileKnown,
) {
  bool fromFile(AnimalField field) => local.values[field] == file.values[field]
      ? _preferFileStamp(
          local.stamps[field]!,
          file.stamps[field]!,
          localKnown,
          fileKnown,
        )
      : takesFile(field);
  return HerdAnimal(
    id: local.id,
    values: {
      for (final field in AnimalField.values)
        field: (fromFile(field) ? file : local).values[field],
    },
    stamps: {
      for (final field in AnimalField.values)
        field: (fromFile(field) ? file : local).stamps[field]!,
    },
  );
}

bool _hasFutureDates(HerdSnapshot file, Iterable<FieldStamp> stamps) {
  final exportedAt = file.exportedAt;
  if (exportedAt == null) {
    return false;
  }
  final limit = exportedAt.add(_futureTolerance).millisecondsSinceEpoch;
  return stamps.any((stamp) => (stamp.at ?? 0) > limit);
}

/// Brincos que passam a se repetir por causa da importação.
List<String> _repeatedEarTags(
  Map<String, HerdAnimal> local,
  List<HerdAnimal> newAnimals,
  List<AnimalChange> changes,
) {
  final result = {
    for (final animal in local.values) animal.id: animal.earTag,
    for (final animal in newAnimals) animal.id: animal.earTag,
  };
  final touched = {for (final animal in newAnimals) animal.id};
  for (final change in changes) {
    for (final diff in change.diffs) {
      if (diff.field == AnimalField.earTag && diff.takesFileByDefault) {
        result[change.id] = diff.fileValue;
        touched.add(change.id);
      }
    }
  }
  final owners = <String, List<String>>{};
  for (final MapEntry(key: id, value: tag) in result.entries) {
    if (tag != null && tag.trim().isNotEmpty) {
      owners.putIfAbsent(tag.trim().toLowerCase(), () => []).add(id);
    }
  }
  return [
    for (final ids in owners.values)
      if (ids.length > 1 && ids.any(touched.contains)) result[ids.first]!,
  ];
}
