import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/models/herd.dart';
import 'package:vet_plus/services/herd_export_scope.dart';

import 'support/herd_samples.dart';

void main() {
  final old = DateTime(2026, 11, 1, 10);
  final recent = DateTime(2026, 12, 18, 10);
  final week = (from: DateTime(2026, 12, 13), to: DateTime(2026, 12, 19));
  late FakeDevice device;

  setUp(() {
    device = FakeDevice('a', ana)
      ..create('parado', old)
      ..create('editado', old)
      ..create('comEvento', old)
      ..addEvent('antigo', 'comEvento', old)
      ..edit('editado', AnimalField.status, 'Gravida', recent)
      ..addEvent('novo', 'comEvento', recent)
      ..addEvent('retroativo', 'comEvento', recent, date: old);
  });

  test('período: animais que mudaram ou tiveram evento, sempre inteiros', () {
    final result = selectScope(
      device.snapshot,
      ExportScope(from: week.from, to: week.to),
    );
    expect(result.isPartial, isTrue);
    expect(result.animals.map((a) => a.id), {'editado', 'comEvento'});
    expect(result.animals.first.stamps.length, AnimalField.values.length);
    expect(result.events.map((e) => e.id), {'novo', 'retroativo'});
    expect(result.known, same(device.known));
  });

  test('período e animais escolhidos se combinam', () {
    final result = selectScope(
      device.snapshot,
      ExportScope(
        from: week.from,
        to: week.to,
        animalIds: const {'editado', 'parado'},
      ),
    );
    expect(result.animals.map((a) => a.id), ['editado']);
    expect(result.events, isEmpty);
  });

  test('só animais: vão com todos os eventos', () {
    final result = selectScope(
      device.snapshot,
      const ExportScope(animalIds: {'comEvento'}),
    );
    expect(result.animals.map((a) => a.id), ['comEvento']);
    expect(result.events.length, 3);
  });
}
