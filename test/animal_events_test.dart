import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/models/breed.dart';
import 'package:vet_plus/models/event.dart';
import 'package:vet_plus/components/event_type_badge.dart';
import 'package:vet_plus/providers/event_provider.dart';
import 'package:vet_plus/repositories/vet_plus_repository.dart';
import 'package:vet_plus/screens/animal_events_screen.dart';
import 'package:vet_plus/services/api_client.dart';

Breed _breed() => Breed(
  id: 'breed-1',
  name: 'Holandesa',
  type: 'Taurina',
  predominantColors: const [],
  temperament: 'Calmo',
  morphology: const {},
  production: const {},
  reproduction: const {},
  adaptation: const {},
  health: const {},
  efficiency: const {},
);

Animal _animal(String id) => Animal(
  id: id,
  breed: _breed(),
  name: 'Mimosa',
  description: 'Animal leiteiro',
  birthDate: DateTime(2023, 2, 3),
  status: 'Disponivel',
);

Event _event(String id, String animalId) => Event(
  id: id,
  animalId: animalId,
  type: 'Nutricional',
  description: 'Suplementação',
  eventDate: DateTime(2026, 12, 16, 10, 30),
);

class _FakeEventRepository implements EventRepository {
  final Map<String, List<Event>> eventsByAnimal = {};
  Object? listFailure;
  Object? createFailure;
  String? requestedAnimalId;
  EventCreate? submittedEvent;

  @override
  Future<List<Event>> listForAnimal(String animalId) async {
    requestedAnimalId = animalId;
    final error = listFailure;
    if (error != null) {
      throw error;
    }
    return eventsByAnimal[animalId] ?? [];
  }

  @override
  Future<Event> createEvent(EventCreate event) async {
    final error = createFailure;
    if (error != null) {
      throw error;
    }
    submittedEvent = event;
    final created = Event(
      id: 'event-created',
      animalId: event.animalId,
      type: event.type,
      description: event.description,
      eventDate: event.eventDate ?? DateTime(2026, 12, 16),
    );
    eventsByAnimal[event.animalId] = [
      ...eventsByAnimal[event.animalId] ?? [],
      created,
    ];
    return created;
  }
}

void main() {
  test(
    'loads events for the requested animal and preserves service errors',
    () async {
      final repository = _FakeEventRepository()
        ..eventsByAnimal['animal-1'] = [_event('event-1', 'animal-1')];
      final provider = EventProvider(repository);

      await provider.loadForAnimal('animal-1');

      expect(repository.requestedAnimalId, 'animal-1');
      expect(provider.events.single.id, 'event-1');
      expect(provider.error, isNull);

      repository.listFailure = const ApiClientException(
        statusCode: 503,
        message: 'Backend unavailable',
      );
      await provider.loadForAnimal('animal-2');

      expect(provider.error, 'Backend unavailable');
      expect(provider.events, isEmpty);
    },
  );

  testWidgets('shows an animal event and its associated animal ID', (
    WidgetTester tester,
  ) async {
    final repository = _FakeEventRepository()
      ..eventsByAnimal['animal-1'] = [_event('event-1', 'animal-1')];
    await tester.pumpWidget(
      MaterialApp(
        home: AnimalEventsScreen(
          animal: _animal('animal-1'),
          provider: EventProvider(repository),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(repository.requestedAnimalId, 'animal-1');
    expect(find.text('Suplementação'), findsOneWidget);
    // O card exibe o selo do tipo (ícone + rótulo) e o subtítulo com o mesmo
    // tipo: redundância deliberada de FR-009.
    expect(find.byType(EventTypeBadge), findsOneWidget);
    expect(find.textContaining('Nutricional'), findsNWidgets(2));
  });

  testWidgets('shows explicit empty and error event states', (
    WidgetTester tester,
  ) async {
    final emptyRepository = _FakeEventRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: AnimalEventsScreen(
          animal: _animal('animal-1'),
          provider: EventProvider(emptyRepository),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Nenhum evento encontrado.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    final errorRepository = _FakeEventRepository()
      ..listFailure = const ApiClientException(
        statusCode: 503,
        message: 'Backend unavailable',
      );
    await tester.pumpWidget(
      MaterialApp(
        home: AnimalEventsScreen(
          animal: _animal('animal-1'),
          provider: EventProvider(errorRepository),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Backend unavailable'), findsOneWidget);
  });

  testWidgets(
    'validates description and creates a dated event for the animal',
    (WidgetTester tester) async {
      final repository = _FakeEventRepository();
      await tester.pumpWidget(
        MaterialApp(
          // O seletor de data (VetDateField) exige MaterialLocalizations.
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('pt', 'BR')],
          locale: const Locale('pt', 'BR'),
          home: AnimalEventsScreen(
            animal: _animal('animal-1'),
            provider: EventProvider(repository),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // O card de estado vazio (T026) deixou o formulário abaixo da viewport
      // de teste (800x600): rola até o botão antes de tocar, como o usuário.
      await tester.ensureVisible(find.text('REGISTRAR EVENTO'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('REGISTRAR EVENTO'));
      await tester.pumpAndSettle();
      expect(find.text('Informe a descrição do evento.'), findsOneWidget);
      expect(repository.submittedEvent, isNull);

      await tester.enterText(
        find.byKey(const Key('event-description')),
        'Suplementação mineral',
      );

      // A data agora vem do seletor pt-BR (VetDateField), não de texto livre.
      await tester.tap(find.byKey(const Key('event-date')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('20'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('event-type')));
      await tester.pumpAndSettle();

      for (final type in [
        'Nutricional',
        'Reprodutivo',
        'Saúde',
        'Performance',
        'Geral',
      ]) {
        expect(find.text(type), findsWidgets);
      }
      await tester.tap(find.text('Saúde').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('REGISTRAR EVENTO'));
      await tester.pumpAndSettle();

      expect(repository.submittedEvent?.animalId, 'animal-1');
      expect(repository.submittedEvent?.type, 'Saúde');
      expect(repository.submittedEvent?.description, 'Suplementação mineral');
      expect(repository.submittedEvent?.eventDate, DateTime(2026, 12, 20));
      expect(find.text('Evento registrado com sucesso.'), findsOneWidget);
      expect(repository.eventsByAnimal['animal-1']?.single.id, 'event-created');
    },
  );
}
