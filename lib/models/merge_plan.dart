import 'breed_catalog.dart';
import 'herd.dart';

/// Destino do arquivo neste aparelho (`contracts/merge.md`).
enum MergeTarget { newFarm, sameHerd }

enum FieldOutcome { keepLocal, takeFile, conflict }

/// Campo com valores diferentes nos dois lados.
class FieldDiff {
  const FieldDiff({
    required this.field,
    required this.localValue,
    required this.fileValue,
    required this.localStamp,
    required this.fileStamp,
    required this.outcome,
  });

  final AnimalField field;
  final String? localValue;
  final String? fileValue;
  final FieldStamp localStamp;
  final FieldStamp fileStamp;
  final FieldOutcome outcome;

  bool get fileIsNewer => fileStamp.compareRecency(localStamp) > 0;

  /// Valor que fica se a pessoa não mudar nada.
  bool get takesFileByDefault => switch (outcome) {
    FieldOutcome.keepLocal => false,
    FieldOutcome.takeFile => true,
    FieldOutcome.conflict => fileIsNewer,
  };
}

/// Animal que existe nos dois lados e muda, ou tem conflito.
class AnimalChange {
  const AnimalChange({
    required this.local,
    required this.file,
    required this.diffs,
  });

  final HerdAnimal local;
  final HerdAnimal file;
  final List<FieldDiff> diffs;

  String get id => local.id;

  Iterable<FieldDiff> get conflicts =>
      diffs.where((diff) => diff.outcome == FieldOutcome.conflict);
}

/// Conflitos decididos: `true` fica com o valor do arquivo.
typedef ConflictChoices = Map<(String animalId, AnimalField field), bool>;

/// Resultado da comparação entre o aparelho e um arquivo. Nada foi gravado.
class MergePlan {
  const MergePlan({
    required this.target,
    required this.file,
    required this.local,
    required this.newAnimals,
    required this.changes,
    required this.restamped,
    required this.newEvents,
    required this.known,
    required this.hasFutureDates,
    required this.repeatedEarTags,
    this.breedChanges = const BreedMergeResult(),
  });

  final MergeTarget target;
  final HerdSnapshot file;
  final HerdSnapshot? local;
  final List<HerdAnimal> newAnimals;
  final List<AnimalChange> changes;

  /// Animais sem mudança visível, só com carimbos mais recentes.
  final List<HerdAnimal> restamped;
  final List<HerdEvent> newEvents;

  /// Já com o arquivo, ainda sem as resoluções de conflito.
  final SeenNumbers known;
  final bool hasFutureDates;
  final List<String> repeatedEarTags;

  /// Raças do arquivo que o aparelho ainda não tem ou tem em versão menor.
  final BreedMergeResult breedChanges;

  int get conflictCount =>
      changes.where((change) => change.conflicts.isNotEmpty).length;

  int get updatedCount => changes
      .where(
        (change) =>
            change.diffs.any((diff) => diff.outcome == FieldOutcome.takeFile),
      )
      .length;

  bool get hasNews =>
      target != MergeTarget.sameHerd ||
      newAnimals.isNotEmpty ||
      changes.isNotEmpty ||
      newEvents.isNotEmpty ||
      breedChanges.added.isNotEmpty ||
      breedChanges.updated.isNotEmpty;
}

/// O que deve ser gravado em um único lote.
class HerdImport {
  const HerdImport({
    required this.plan,
    required this.updatedAnimals,
    required this.known,
  });

  final MergePlan plan;
  final List<HerdAnimal> updatedAnimals;
  final SeenNumbers known;
}
