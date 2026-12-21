import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/models/breed.dart';
import 'package:vet_plus/models/breed_catalog.dart';

import 'support/breed_fakes.dart';

void main() {
  BreedMergeResult list(List<Breed> stored, List<Breed> incoming) =>
      BreedMerge.apply(
        stored,
        incoming,
        source: BreedSource.list,
        retireMissing: true,
      );

  test('adds a breed the device does not have', () {
    final result = list([], [testBreed('a')]);
    expect(result.added.map((b) => b.id), ['a']);
    expect(result.writes.single.offered, isTrue);
  });

  test('updates only when the incoming version is higher', () {
    final stored = [testBreed('a', version: 2, temperament: 'Antigo')];
    expect(
      list(stored, [
        testBreed('a', version: 3, temperament: 'Novo'),
      ]).updated.single.temperament,
      'Novo',
    );
    expect(list(stored, [testBreed('a', version: 2)]).writes, isEmpty);
    expect(list(stored, [testBreed('a', version: 1)]).writes, isEmpty);
  });

  test('retires a list breed the list no longer brings', () {
    final result = list([testBreed('a'), testBreed('b')], [testBreed('a')]);
    expect(result.retired.single.id, 'b');
    expect(result.retired.single.offered, isFalse);
  });

  test('never retires a breed that came from a file', () {
    final result = list(
      [testBreed('f', source: BreedSource.file)],
      [testBreed('a')],
    );
    expect(result.retired, isEmpty);
  });

  test('does not retire twice and keeps a retired breed retired', () {
    final stored = [testBreed('b', offered: false)];
    final result = list(stored, [testBreed('b', version: 1)]);
    expect(result.writes, isEmpty);
  });

  test('a higher version brings a retired breed back', () {
    final result = list(
      [testBreed('b', offered: false)],
      [testBreed('b', version: 2)],
    );
    expect(result.updated.single.offered, isTrue);
  });

  test('a list takes over a file breed without duplicating it', () {
    final result = list(
      [testBreed('a', source: BreedSource.file)],
      [testBreed('a')],
    );
    expect(result.added, isEmpty);
    expect(result.updated, isEmpty);
    expect(result.writes.single.source, BreedSource.list);
  });

  test('a file never retires and marks new breeds as file', () {
    final result = BreedMerge.apply(
      [testBreed('a')],
      [testBreed('n')],
      source: BreedSource.file,
      retireMissing: false,
    );
    expect(result.retired, isEmpty);
    expect(result.added.single.source, BreedSource.file);
    expect(result.writes.map((b) => b.id), ['n']);
  });

  test('a file with an older version leaves the device breed alone', () {
    final result = BreedMerge.apply(
      [testBreed('a', version: 3)],
      [testBreed('a', version: 2)],
      source: BreedSource.file,
      retireMissing: false,
    );
    expect(result.writes, isEmpty);
  });
}
