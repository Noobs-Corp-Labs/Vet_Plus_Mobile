import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/models/herd.dart';
import 'package:vet_plus/models/merge_plan.dart';
import 'package:vet_plus/services/herd_export_scope.dart';
import 'package:vet_plus/services/herd_merge.dart';

import 'support/herd_samples.dart';

/// [to] importa o que [from] exportaria agora.
MergePlan _import(
  FakeDevice from,
  FakeDevice to, {
  ConflictChoices choices = const {},
  ExportScope? scope,
  DateTime? now,
}) {
  final herd = from.snapshot;
  final file = scope == null ? herd : selectScope(herd, scope);
  final plan = mergeHerds(
    local: to.animals.isEmpty && to.known.replicas.isEmpty ? null : to.snapshot,
    file: file,
  );
  final result = resolveMerge(
    plan,
    choices: choices,
    replica: to.replica,
    now: now ?? DateTime(2026, 12, 19),
  );
  for (final animal in [...plan.newAnimals, ...result.updatedAnimals]) {
    to.animals[animal.id] = animal;
  }
  for (final event in plan.newEvents) {
    to.events[event.id] = event;
  }
  to.known = result.known;
  return plan;
}

void _expectEqualHerds(FakeDevice a, FakeDevice b) {
  expect(a.animals.keys.toSet(), b.animals.keys.toSet());
  for (final id in a.animals.keys) {
    expect(a.valuesOf(id), b.valuesOf(id), reason: id);
  }
  expect(a.events.keys.toSet(), b.events.keys.toSet());
}

void main() {
  DateTime day(int value) => DateTime(2026, 12, value, 8);
  late FakeDevice a;
  late FakeDevice b;

  setUp(() {
    a = FakeDevice('ra', ana)
      ..create('estrela', day(1), earTag: 'BR-1')
      ..create('lua', day(1), earTag: 'BR-2')
      ..addEvent('e1', 'estrela', day(1));
    b = FakeDevice('rb', bia);
    expect(_import(a, b).target, MergeTarget.newFarm);
  });

  test('1. importar o mesmo arquivo de novo não traz novidades', () {
    expect(_import(a, b).hasNews, isFalse);
    _expectEqualHerds(a, b);
  });

  test('2. ida e volta deixa os rebanhos iguais e reúne os eventos', () {
    a.edit('estrela', AnimalField.status, 'Gravida', day(2));
    a.addEvent('e2', 'estrela', day(2));
    b.create('sol', day(3));
    b.addEvent('e3', 'estrela', day(3));
    final plan = _import(a, b);
    expect(plan.newEvents.map((e) => e.id), ['e2']);
    expect(plan.conflictCount, 0);
    _import(b, a);
    _expectEqualHerds(a, b);
    expect(a.events.keys, containsAll(['e1', 'e2', 'e3']));
    expect(a.events['e3']!.author, bia);
  });

  test('3. campos diferentes do mesmo animal: as duas mudanças ficam', () {
    a.edit('estrela', AnimalField.status, 'Gravida', day(2));
    b.edit('estrela', AnimalField.name, 'Estrela Nova', day(3));
    final plan = _import(a, b);
    expect(plan.conflictCount, 0);
    expect(plan.updatedCount, 1);
    expect(b.valuesOf('estrela')[AnimalField.status], 'Gravida');
    expect(b.valuesOf('estrela')[AnimalField.name], 'Estrela Nova');
  });

  test(
    '4. conflito: sugere o mais recente e não volta depois de resolvido',
    () {
      a.edit('estrela', AnimalField.status, 'Gravida', day(5));
      b.edit('estrela', AnimalField.status, 'Lactante', day(4));
      final plan = _import(
        a,
        b,
        choices: {('estrela', AnimalField.status): false},
      );
      final diff = plan.changes.single.conflicts.single;
      expect(diff.takesFileByDefault, isTrue);
      expect(diff.localStamp.by, bia);
      expect(diff.fileStamp.by, ana);
      expect(b.valuesOf('estrela')[AnimalField.status], 'Lactante');
      final stamp = b.animals['estrela']!.stamps[AnimalField.status]!;
      expect(stamp.by, bia);
      expect(stamp.writtenAt, day(4));

      final back = _import(b, a);
      expect(back.conflictCount, 0);
      _expectEqualHerds(a, b);
      expect(_import(a, b).hasNews, isFalse);
    },
  );

  test('5. resoluções diferentes nos dois lados voltam como conflito', () {
    a.edit('estrela', AnimalField.status, 'Gravida', day(5));
    b.edit('estrela', AnimalField.status, 'Lactante', day(4));
    final frozenA = a.snapshot;
    const key = ('estrela', AnimalField.status);
    _import(b, a, choices: {key: false});
    final planB = mergeHerds(local: b.snapshot, file: frozenA);
    final resolved = resolveMerge(
      planB,
      choices: {key: false},
      replica: b.replica,
      now: day(6),
    );
    b.animals['estrela'] = resolved.updatedAnimals.single;
    b.known = resolved.known;

    expect(_import(a, b, choices: {key: true}).conflictCount, 1);
    expect(_import(b, a).conflictCount, 0);
    _expectEqualHerds(a, b);
  });

  test('6. três cópias, em qualquer ordem, sem perder mudança', () {
    final c = FakeDevice('rc', const Author(id: 'caio', name: 'Caio'));
    _import(b, c);
    a.edit('estrela', AnimalField.status, 'Gravida', day(2));
    b.edit('estrela', AnimalField.description, 'mansa', day(3));
    c.edit('estrela', AnimalField.earTag, null, day(4));
    c.edit('lua', AnimalField.status, 'Lactante', day(4));
    for (final (from, to) in [(c, a), (a, b), (b, c), (c, a), (a, b)]) {
      expect(_import(from, to).conflictCount, 0);
    }
    _expectEqualHerds(a, b);
    _expectEqualHerds(b, c);
    expect(a.valuesOf('estrela'), {
      ...sampleValues,
      AnimalField.name: 'estrela',
      AnimalField.status: 'Gravida',
      AnimalField.description: 'mansa',
      AnimalField.earTag: null,
    });
    expect(a.valuesOf('lua')[AnimalField.status], 'Lactante');
  });

  test('6b. conflito resolvido por um não reaparece no terceiro', () {
    final c = FakeDevice('rc', const Author(id: 'caio', name: 'Caio'));
    _import(b, c);
    a.edit('estrela', AnimalField.status, 'Gravida', day(5));
    b.edit('estrela', AnimalField.status, 'Lactante', day(4));
    _import(a, c);
    expect(_import(b, c).conflictCount, 1);
    expect(_import(c, a).conflictCount, 0);
    expect(_import(c, b).conflictCount, 0);
    _expectEqualHerds(a, b);
    expect(_import(a, c).hasNews, isFalse);
    expect(_import(b, c).hasNews, isFalse);
  });

  test('7. parcial seguido do completo: o que ficou de fora ainda chega', () {
    a.edit('lua', AnimalField.status, 'Lactante', day(10));
    a.edit('estrela', AnimalField.status, 'Gravida', day(18));
    final partial = _import(
      a,
      b,
      scope: ExportScope(from: day(17), to: day(19)),
    );
    expect(partial.changes.map((c) => c.id), ['estrela']);
    expect(b.valuesOf('lua')[AnimalField.status], 'Disponivel');

    final full = _import(a, b);
    expect(full.conflictCount, 0);
    expect(full.changes.map((c) => c.id), ['lua']);
    _expectEqualHerds(a, b);
  });

  test('7b. parcial, edição local e devolução: sem conflito falso', () {
    a.edit('lua', AnimalField.status, 'Lactante', day(10));
    a.edit('estrela', AnimalField.status, 'Gravida', day(18));
    _import(
      a,
      b,
      scope: ExportScope(from: day(17), to: day(19)),
    );
    b.edit('estrela', AnimalField.status, 'Lactante', day(19));
    expect(_import(a, b).conflictCount, 0);
    expect(b.valuesOf('estrela')[AnimalField.status], 'Lactante');
    expect(_import(b, a).conflictCount, 0);
    _expectEqualHerds(a, b);
  });

  test('8. desfazer com nova identidade não reutiliza números', () {
    a.edit('estrela', AnimalField.status, 'Gravida', day(5));
    b.edit('estrela', AnimalField.status, 'Lactante', day(4));
    final before = (animals: Map.of(b.animals), known: b.known);
    _import(a, b, choices: {('estrela', AnimalField.status): false});
    final sentAfterImport = b.snapshot;

    b.animals = before.animals;
    b.known = before.known;
    b.replica = 'rb2';
    b.edit('lua', AnimalField.description, 'depois', day(6));

    final plan = mergeHerds(local: b.snapshot, file: sentAfterImport);
    expect(
      plan.changes.any((change) => change.id == 'lua'),
      isFalse,
      reason: 'a edição feita depois de desfazer é a mais nova',
    );
    expect(b.known.maxOf('rb2'), 0);
  });

  test('valores iguais mudados dos dois lados não são conflito', () {
    a.edit('estrela', AnimalField.status, 'Gravida', day(2));
    b.edit('estrela', AnimalField.status, 'Gravida', day(3));
    expect(_import(a, b).hasNews, isFalse);
    expect(_import(b, a).hasNews, isFalse);
    a.edit('estrela', AnimalField.status, 'Lactante', day(4));
    expect(_import(b, a).conflictCount, 0);
    expect(a.valuesOf('estrela')[AnimalField.status], 'Lactante');
  });

  test('cada fazenda converge sozinha, em qualquer ordem', () {
    FakeDevice copyOf(FakeDevice source, String replica) =>
        FakeDevice(replica, bia, home: source.home);
    final other = FakeDevice('rx', ana, home: outraFazenda)
      ..create('serena', day(1));
    // Dois aparelhos recebem as duas fazendas em ordens trocadas.
    final first = [copyOf(a, 'p1'), copyOf(other, 'p2')];
    final second = [copyOf(a, 'q1'), copyOf(other, 'q2')];
    _import(a, first[0]);
    _import(other, first[1]);
    _import(other, second[1]);
    _import(a, second[0]);

    first[0].edit('estrela', AnimalField.status, 'Gravida', day(2));
    second[0].edit('estrela', AnimalField.status, 'Lactante', day(3));
    second[1].edit('serena', AnimalField.name, 'Sereia', day(3));
    for (final farm in [0, 1]) {
      _import(first[farm], second[farm]);
      _import(second[farm], first[farm]);
      _expectEqualHerds(first[farm], second[farm]);
    }
    expect(first[0].valuesOf('estrela')[AnimalField.status], 'Lactante');
    expect(first[0].animals.keys, isNot(contains('serena')));
    expect(first[1].animals.keys, ['serena']);
  });

  test('avisa datas no futuro e brincos repetidos', () {
    b.create('nova', day(2), earTag: 'br-2 ');
    b.edit('estrela', AnimalField.status, 'Gravida', day(30));
    final file = HerdSnapshot(
      farm: farm,
      known: b.known,
      animals: b.animals.values.toList(),
      events: const [],
      exportedAt: day(5),
    );
    final plan = mergeHerds(local: a.snapshot, file: file);
    expect(plan.hasFutureDates, isTrue);
    expect(plan.repeatedEarTags, hasLength(1));
    expect(_import(a, b).repeatedEarTags, isEmpty);
  });
}
