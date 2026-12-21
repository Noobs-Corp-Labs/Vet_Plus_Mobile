import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:vet_plus/models/event.dart';
import 'package:vet_plus/utils/event_grouping.dart';

Event _event({
  required String id,
  required DateTime eventDate,
  String type = 'Geral',
}) => Event(
  id: id,
  animalId: 'animal-1',
  type: type,
  description: 'desc $id',
  eventDate: eventDate,
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
  });

  test('shows empty map for empty list', () {
    final groups = groupEventsByMonth(const <Event>[]);

    expect(groups, isEmpty);
    expect(groups, isA<Map<String, List<Event>>>());
  });

  test('labels months in uppercase pt-BR', () {
    final groups = groupEventsByMonth([
      _event(id: 'e1', eventDate: DateTime(2026, 12, 10)),
      _event(id: 'e2', eventDate: DateTime(2026, 5, 3)),
    ]);

    expect(groups.keys, ['DEZEMBRO 2026', 'MAIO 2026']);
  });

  test('separates same month across different years', () {
    final groups = groupEventsByMonth([
      _event(id: 'e1', eventDate: DateTime(2025, 5, 3)),
      _event(id: 'e2', eventDate: DateTime(2026, 5, 3)),
    ]);

    expect(groups.keys, ['MAIO 2026', 'MAIO 2025']);
  });

  test('orders months descending', () {
    final groups = groupEventsByMonth([
      _event(id: 'e1', eventDate: DateTime(2025, 1, 15)),
      _event(id: 'e2', eventDate: DateTime(2026, 12, 1)),
      _event(id: 'e3', eventDate: DateTime(2026, 3, 20)),
    ]);

    expect(groups.keys, ['DEZEMBRO 2026', 'MARÇO 2026', 'JANEIRO 2025']);
  });

  test('orders events inside a month by eventDate descending', () {
    final groups = groupEventsByMonth([
      _event(id: 'early', eventDate: DateTime(2026, 12, 1)),
      _event(id: 'late', eventDate: DateTime(2026, 12, 28)),
      _event(id: 'middle', eventDate: DateTime(2026, 12, 14)),
    ]);

    final december = groups['DEZEMBRO 2026']!;
    expect(december.map((e) => e.id), ['late', 'middle', 'early']);
  });

  test('orders future scheduled events before past ones in same month', () {
    final groups = groupEventsByMonth([
      _event(id: 'past', eventDate: DateTime(2026, 6, 2)),
      _event(id: 'future', eventDate: DateTime(2026, 6, 25)),
      _event(id: 'today', eventDate: DateTime(2026, 6, 12)),
    ]);

    expect(groups['JUNHO 2026']!.map((e) => e.id), ['future', 'today', 'past']);
  });

  test('preserves insertion order and covers all events exactly once', () {
    final events = [
      _event(id: 'a', eventDate: DateTime(2026, 12, 5)),
      _event(id: 'b', eventDate: DateTime(2026, 12, 1)),
      _event(id: 'c', eventDate: DateTime(2026, 11, 9)),
      _event(id: 'd', eventDate: DateTime(2027, 1, 2)),
    ];

    final groups = groupEventsByMonth(events);
    final flattened = groups.values.expand((e) => e).toList();

    // A ordem de iteração do mapa é a de inserção (meses DESC).
    expect(groups.keys.toList(), [
      'JANEIRO 2027',
      'DEZEMBRO 2026',
      'NOVEMBRO 2026',
    ]);
    expect(flattened.map((e) => e.id).toSet(), {'a', 'b', 'c', 'd'});
    expect(flattened, hasLength(4));
  });

  test('datas muito antigas agrupam e ordenam sem erro', () {
    final groups = groupEventsByMonth([
      _event(id: 'velho', eventDate: DateTime(1, 1, 1, 12)),
      _event(id: 'novo', eventDate: DateTime(2026, 12, 10)),
      _event(id: 'medio', eventDate: DateTime(1999, 5, 3)),
    ]);

    expect(groups.keys, ['DEZEMBRO 2026', 'MAIO 1999', 'JANEIRO 0001']);
  });
}
