import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/models/herd.dart';

import 'support/herd_samples.dart';

FieldStamp _stamp(String replica, int number, {int? at}) =>
    FieldStamp(replica: replica, number: number, at: at, by: ana);

void main() {
  test('números avulsos completam a sequência quando a lacuna some', () {
    final partial = SeenNumbers({'a': 2}).withStamps([_stamp('a', 5)]);
    expect(partial.maxOf('a'), 2);
    expect(partial.extraOf('a'), {5});
    expect(partial.sees(_stamp('a', 5)), isTrue);
    expect(partial.sees(_stamp('a', 4)), isFalse);

    final complete = partial.withStamps([_stamp('a', 4), _stamp('a', 3)]);
    expect(complete.maxOf('a'), 5);
    expect(complete.extraOf('a'), isEmpty);
  });

  test('união fica com o maior de cada cópia e cobre os avulsos', () {
    final union = SeenNumbers(
      {'a': 2},
      {
        'a': {4},
        'b': {1},
      },
    ).union(SeenNumbers({'a': 3, 'c': 0}));
    expect(union.maxOf('a'), 4);
    expect(union.maxOf('b'), -1);
    expect(union.extraOf('b'), {1});
    expect(union.maxOf('c'), 0);
    expect(union.sees(_stamp('d', 0)), isFalse);
  });

  test('mais recente: data, depois uma ordem igual em todos os aparelhos', () {
    expect(_stamp('a', 0, at: 1).compareRecency(_stamp('z', 9)), isPositive);
    expect(
      _stamp('a', 0, at: 1).compareRecency(_stamp('b', 0, at: 2)),
      isNegative,
    );
    expect(_stamp('b', 0).compareRecency(_stamp('a', 7)), isPositive);
    expect(_stamp('a', 1).compareRecency(_stamp('a', 0)), isPositive);
  });

  test('o período inclui os dois dias', () {
    final scope = ExportScope(
      from: DateTime(2026, 12, 13),
      to: DateTime(2026, 12, 19),
    );
    expect(scope.includesDay(DateTime(2026, 12, 13)), isTrue);
    expect(scope.includesDay(DateTime(2026, 12, 19, 23, 59)), isTrue);
    expect(scope.includesDay(DateTime(2026, 12, 20)), isFalse);
    expect(scope.includesDay(DateTime(2026, 12, 12, 23)), isFalse);
    expect(scope.includesDay(null), isFalse);
  });
}
