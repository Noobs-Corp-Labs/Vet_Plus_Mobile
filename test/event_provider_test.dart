import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/models/event.dart';
import 'package:vet_plus/providers/event_provider.dart';
import 'package:vet_plus/repositories/vet_plus_repository.dart';

/// In-memory [EventRepository] — no Firestore, no plugins.
class _FakeEventRepository implements EventRepository {
  _FakeEventRepository({List<Event>? initial})
    : _events = List<Event>.of(initial ?? const <Event>[]);

  final List<Event> _events;
  int createCalls = 0;
  EventCreate? lastCreate;

  @override
  Future<List<Event>> listForAnimal(String animalId) async =>
      _events.where((event) => event.animalId == animalId).toList();

  @override
  Future<Event> createEvent(EventCreate event) async {
    createCalls++;
    lastCreate = event;
    final created = Event(
      id: 'created-$createCalls',
      animalId: event.animalId,
      type: event.type,
      description: event.description,
      eventDate: event.eventDate ?? DateTime(2026, 12, 19),
    );
    _events.insert(0, created);
    return created;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

Event _event({
  required String id,
  String animalId = 'animal-1',
  String type = 'Geral',
  DateTime? eventDate,
}) => Event(
  id: id,
  animalId: animalId,
  type: type,
  description: 'desc $id',
  eventDate: eventDate ?? DateTime(2026, 12, 1),
);

void main() {
  group('EventProvider.visibleEvents', () {
    test('typeFilter null mostra todos os tipos', () async {
      final provider = EventProvider(
        _FakeEventRepository(
          initial: [
            _event(id: 'a', type: 'Nutricional'),
            _event(id: 'b', type: 'Saúde'),
            _event(id: 'c', type: 'Geral'),
          ],
        ),
      );
      await provider.loadForAnimal('animal-1');

      expect(provider.typeFilter, isNull);
      expect(provider.visibleEvents.map((event) => event.id), ['a', 'b', 'c']);
    });

    test('typeFilter usa o valor cru do tipo', () async {
      final provider = EventProvider(
        _FakeEventRepository(
          initial: [
            _event(id: 'a', type: 'Nutricional'),
            _event(id: 'b', type: 'Saúde'),
            _event(id: 'c', type: 'Nutricional'),
          ],
        ),
      );
      await provider.loadForAnimal('animal-1');

      var notifications = 0;
      provider.addListener(() => notifications++);

      provider.typeFilter = 'Saúde';

      expect(notifications, 1);
      expect(provider.visibleEvents.map((event) => event.id), ['b']);

      // Assigning the same value must not notify again.
      provider.typeFilter = 'Saúde';
      expect(notifications, 1);

      provider.typeFilter = null;
      expect(provider.visibleEvents.map((event) => event.id), ['a', 'b', 'c']);
    });

    test('dayFilter matches the same date ignoring the time', () async {
      final provider = EventProvider(
        _FakeEventRepository(
          initial: [
            _event(id: 'a', eventDate: DateTime(2026, 12, 10, 8, 30)),
            _event(id: 'b', eventDate: DateTime(2026, 12, 11)),
            _event(id: 'c', eventDate: DateTime(2026, 12, 10, 23, 59)),
          ],
        ),
      );
      await provider.loadForAnimal('animal-1');

      provider.dayFilter = DateTime(2026, 12, 10, 15, 0);

      expect(
        provider.visibleEvents.map((event) => event.id),
        ['c', 'a'],
        reason: 'only Dec 10 (any hour), ordered by eventDate DESC',
      );

      provider.dayFilter = null;
      expect(provider.visibleEvents.map((event) => event.id), ['b', 'c', 'a']);
    });

    test('typeFilter and dayFilter combine with AND', () async {
      final provider = EventProvider(
        _FakeEventRepository(
          initial: [
            _event(
              id: 'a',
              type: 'Nutricional',
              eventDate: DateTime(2026, 12, 10),
            ),
            _event(id: 'b', type: 'Saúde', eventDate: DateTime(2026, 12, 10)),
            _event(
              id: 'c',
              type: 'Nutricional',
              eventDate: DateTime(2026, 12, 12),
            ),
          ],
        ),
      );
      await provider.loadForAnimal('animal-1');

      provider.typeFilter = 'Nutricional';
      provider.dayFilter = DateTime(2026, 12, 10);

      expect(provider.visibleEvents.map((event) => event.id), ['a']);
    });

    test('events are ordered by eventDate DESC', () async {
      final provider = EventProvider(
        _FakeEventRepository(
          initial: [
            _event(id: 'old', eventDate: DateTime(2026, 1, 5)),
            _event(id: 'new', eventDate: DateTime(2026, 12, 18)),
            _event(id: 'mid', eventDate: DateTime(2026, 6, 30)),
          ],
        ),
      );
      await provider.loadForAnimal('animal-1');

      expect(
        provider.visibleEvents.map((event) => event.id),
        ['new', 'mid', 'old'],
      );
    });
  });

  group('EventProvider.createEvent', () {
    test('clears typeFilter and dayFilter on success', () async {
      final repository = _FakeEventRepository(
        initial: [
          _event(
            id: 'a',
            type: 'Nutricional',
            eventDate: DateTime(2026, 12, 19),
          ),
        ],
      );
      final provider = EventProvider(repository);
      await provider.loadForAnimal('animal-1');

      provider.typeFilter = 'Saúde';
      provider.dayFilter = DateTime(2026, 12, 19);
      expect(provider.visibleEvents, isEmpty);

      var notifications = 0;
      provider.addListener(() => notifications++);

      final created = await provider.createEvent(
        EventCreate(
          animalId: 'animal-1',
          type: 'Geral',
          description: 'Vacina aplicada',
          eventDate: null,
          createdAt: DateTime(2026, 12, 19, 10),
        ),
      );

      expect(repository.createCalls, 1);
      expect(created, isNotNull);
      expect(provider.typeFilter, isNull);
      expect(provider.dayFilter, isNull);
      expect(provider.isCreating, isFalse);
      expect(provider.createError, isNull);
      // The reset is direct (no extra notification), so both new events are
      // visible right after the create finishes.
      expect(
        provider.visibleEvents.map((event) => event.id),
        ['created-1', 'a'],
      );
      // Sanity: the mock record was appended through loadForAnimal.
      expect(notifications, greaterThan(0));
    });
  });
}
