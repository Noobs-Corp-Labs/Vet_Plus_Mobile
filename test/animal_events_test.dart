import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/models/breed.dart';
import 'package:vet_plus/models/event.dart';
import 'package:vet_plus/models/herd.dart';
import 'package:vet_plus/components/event_type_badge.dart';
import 'package:vet_plus/providers/event_provider.dart';
import 'package:vet_plus/repositories/vet_plus_repository.dart';
import 'package:vet_plus/screens/animal_events_screen.dart';
import 'package:vet_plus/screens/event_register_sheet.dart';
import 'package:vet_plus/services/api_client.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';

import 'support/app_pump.dart';
import 'support/herd_samples.dart';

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

Animal _animal(String id, {String? earTag}) => Animal(
  id: id,
  farmId: 'f1',
  breed: _breed(),
  name: 'Estrela',
  earTag: earTag,
  description: 'Animal leiteiro',
  birthDate: DateTime(2023, 2, 3),
  status: 'Disponivel',
);

Event _event(
  String id,
  String animalId, {
  String type = 'Nutricional',
  String description = 'Suplementação',
  DateTime? eventDate,
  DateTime? createdAt,
}) => Event(
  id: id,
  animalId: animalId,
  type: type,
  description: description,
  eventDate: eventDate ?? DateTime(2026, 12, 16, 10, 30),
  createdAt: createdAt,
);

class _FakeEventRepository implements EventRepository {
  final Map<String, List<Event>> eventsByAnimal = {};
  Object? listFailure;

  @override
  Future<Map<String, List<Authorship>>> authorshipsByAnimal() async => const {};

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
      createdAt: event.createdAt,
    );
    eventsByAnimal[event.animalId] = [
      ...eventsByAnimal[event.animalId] ?? [],
      created,
    ];
    return created;
  }
}

/// Monta a tela com o harness padrão do app: viewport de celular alto
/// (o cabeçalho + chips + lista não cabem em 800x600) e o tema real — os
/// componentes da base visual leem `VetPlusTokens` do `Theme`.
Future<void> _pumpScreen(
  WidgetTester tester, {
  required EventProvider provider,
  String? earTag,
  DateTime? initialDayFilter,
  VoidCallback? onRegisterRequested,
  GlobalKey<ScaffoldMessengerState>? messengerKey,
}) async {
  tester.view.physicalSize = const Size(800, 1800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final home = AnimalEventsScreen(
    animal: _animal('animal-1', earTag: earTag),
    provider: provider,
    initialDayFilter: initialDayFilter,
    onRegisterRequested: onRegisterRequested,
  );

  await tester.pumpWidget(
    MaterialApp(
      theme: VetPlusTheme.light,
      scaffoldMessengerKey: messengerKey,
      // O seletor de data (`VetDateField`) exige MaterialLocalizations; o
      // agrupamento por mês (`DateFormat('MMMM yyyy', 'pt_BR')`) exige os
      // dados de locale carregados em `setUpAll`.
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('pt', 'BR')],
      locale: const Locale('pt', 'BR'),
      home: home,
    ),
  );
  await tester.pumpAndSettle();
}

/// Monta a lista com o FAB ligado à folha real (`showEventRegisterSheet`),
/// reusando o harness padrão — o `context` vem do próprio `AnimalEventsScreen`
/// (descendente do `Navigator` do `MaterialApp`).
Future<void> _pumpSheet(
  WidgetTester tester, {
  required EventProvider provider,
}) async {
  await _pumpScreen(
    tester,
    provider: provider,
    onRegisterRequested: () {
      unawaited(
        showEventRegisterSheet(
          tester.element(find.byType(AnimalEventsScreen)),
          animal: _animal('animal-1'),
          provider: provider,
        ),
      );
    },
  );
  await tester.tap(find.byKey(const Key('fab-new-event')));
  await tester.pumpAndSettle();
}

/// Escolhe [target] no seletor do `VetDateField` pela entrada de texto
/// (locale-independente: não depende de navegar meses no calendário).
Future<void> _pickDate(WidgetTester tester, DateTime target) async {
  await tester.tap(find.byKey(const Key('event-date-calendar')));
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.edit_outlined));
  await tester.pumpAndSettle();
  await tester.enterText(
    find.descendant(
      of: find.byType(DatePickerDialog),
      matching: find.byType(TextField),
    ),
    DateFormat('dd/MM/yyyy').format(target),
  );
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

/// Finders escopados à folha: o rótulo do FAB da lista também é
/// "Registrar evento", então `find.text` sem escopo acusa dois elementos.
Finder _inSheet(Finder matching) =>
    find.descendant(of: find.byType(EventRegisterSheet), matching: matching);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
  });

  test('provides the initial (unfiltered) derivation state', () {
    final repository = _FakeEventRepository()
      ..eventsByAnimal['animal-1'] = [_event('event-1', 'animal-1')];
    final provider = EventProvider(repository);

    // `loadForAnimal` notifica via post-frame callback (correção do
    // "setState during build"); fora de um frame o await nunca resolve, então
    // o carregamento é exercitado nos testes de widget abaixo — que também
    // cobrem o estado de erro ("Backend unavailable").
    expect(provider.events, isEmpty);
    expect(provider.visibleEvents, isEmpty);
    expect(provider.typeFilter, isNull);
    expect(provider.dayFilter, isNull);
    expect(provider.error, isNull);
    expect(provider.isLoading, isFalse);
  });

  testWidgets(
    'loads events for the requested animal and preserves service errors',
    (WidgetTester tester) async {
      final repository = _FakeEventRepository()
        ..eventsByAnimal['animal-1'] = [_event('event-1', 'animal-1')];
      final provider = EventProvider(repository);

      // A carga é acionada pelo `initState` da tela e notificada via
      // post-frame callback (`_notifyAfterBuild`): só o pipeline de frames
      // a conclui — dentro de `tester.runAsync` nenhum frame é bombeado e o
      // await nunca resolve.
      await _pumpScreen(tester, provider: provider);

      expect(repository.requestedAnimalId, 'animal-1');
      expect(provider.events.single.id, 'event-1');
      expect(provider.error, isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();

      final errorRepository = _FakeEventRepository()
        ..listFailure = const ApiClientException(
          statusCode: 503,
          message: 'Backend unavailable',
        );
      final errorProvider = EventProvider(errorRepository);
      await _pumpScreen(tester, provider: errorProvider);

      expect(errorRepository.requestedAnimalId, 'animal-1');
      expect(errorProvider.error, 'Backend unavailable');
      expect(errorProvider.events, isEmpty);
    },
  );

  testWidgets('shows an animal event with the type badge and ear tag', (
    WidgetTester tester,
  ) async {
    final repository = _FakeEventRepository()
      ..eventsByAnimal['animal-1'] = [_event('event-1', 'animal-1')];
    await _pumpScreen(
      tester,
      provider: EventProvider(repository),
      earTag: 'BR001',
    );

    expect(repository.requestedAnimalId, 'animal-1');
    expect(find.text('Suplementação'), findsOneWidget);
    // Selo do tipo (ícone + rótulo) por evento — redundância deliberada.
    expect(find.byType(EventTypeBadge), findsOneWidget);
    // Subtítulo do AppBar: nome · brinco (contrato da tela).
    expect(find.text('Estrela · BR001'), findsOneWidget);
  });

  testWidgets('omits the ear tag separator when the animal has none', (
    WidgetTester tester,
  ) async {
    final repository = _FakeEventRepository()
      ..eventsByAnimal['animal-1'] = [_event('event-1', 'animal-1')];
    await _pumpScreen(tester, provider: EventProvider(repository));

    // Sem brinco, o subtítulo é só o nome: nenhum título monta "nome · null"
    // (o separador "·" também aparece no subtítulo do card, por isso a
    // asserção é sobre o texto exato do AppBar).
    expect(find.text('Estrela'), findsOneWidget);
    expect(find.text('Estrela · null'), findsNothing);
    expect(find.text('Estrela · '), findsNothing);
  });

  testWidgets('groups events by month, most recent first', (
    WidgetTester tester,
  ) async {
    final repository = _FakeEventRepository()
      ..eventsByAnimal['animal-1'] = [
        _event(
          'event-dez',
          'animal-1',
          description: 'Dezembro',
          eventDate: DateTime(2026, 12, 16, 10, 30),
        ),
        _event(
          'event-nov',
          'animal-1',
          description: 'Novembro',
          eventDate: DateTime(2026, 11, 4),
        ),
      ];
    await _pumpScreen(tester, provider: EventProvider(repository));

    const dezKey = Key('month-header-DEZEMBRO 2026');
    const novKey = Key('month-header-NOVEMBRO 2026');
    expect(find.byKey(dezKey), findsOneWidget);
    expect(find.byKey(novKey), findsOneWidget);
    // Ordem visual no scroll: dezembro acima de novembro (mais recente primeiro).
    expect(
      tester.getTopLeft(find.byKey(dezKey)).dy,
      lessThan(tester.getTopLeft(find.byKey(novKey)).dy),
    );
  });

  testWidgets('filters the list by type chip and restores with "Todos"', (
    WidgetTester tester,
  ) async {
    final repository = _FakeEventRepository()
      ..eventsByAnimal['animal-1'] = [
        _event('event-nutri', 'animal-1', description: 'Nutrição'),
        _event(
          'event-saude',
          'animal-1',
          type: 'Saúde',
          description: 'Vacinação',
        ),
      ];
    await _pumpScreen(tester, provider: EventProvider(repository));

    expect(find.text('Nutrição'), findsOneWidget);
    expect(find.text('Vacinação'), findsOneWidget);

    await tester.tap(find.byKey(const Key('chip-type-saude')));
    await tester.pumpAndSettle();
    expect(find.text('Vacinação'), findsOneWidget);
    expect(find.text('Nutrição'), findsNothing);

    await tester.tap(find.byKey(const Key('chip-type-todos')));
    await tester.pumpAndSettle();
    expect(find.text('Nutrição'), findsOneWidget);
    expect(find.text('Vacinação'), findsOneWidget);
  });

  testWidgets('applies the initial day filter and clears it from the chip', (
    WidgetTester tester,
  ) async {
    final repository = _FakeEventRepository()
      ..eventsByAnimal['animal-1'] = [
        _event(
          'event-dez-16',
          'animal-1',
          description: 'Evento do dia',
          eventDate: DateTime(2026, 12, 16, 9),
        ),
        _event(
          'event-dez-17',
          'animal-1',
          description: 'Evento de outro dia',
          eventDate: DateTime(2026, 12, 17, 9),
        ),
      ];
    await _pumpScreen(
      tester,
      provider: EventProvider(repository),
      initialDayFilter: DateTime(2026, 12, 16),
    );

    // Indicador do filtro de dia visível com a data formatada dd/MM/aaaa.
    expect(find.byKey(const Key('events-day-filter')), findsOneWidget);
    expect(find.text('Dia 16/12/2026'), findsOneWidget);

    expect(find.text('Evento do dia'), findsOneWidget);
    expect(find.text('Evento de outro dia'), findsNothing);

    await tester.tap(find.byKey(const Key('events-day-filter-clear')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('events-day-filter')), findsNothing);
    expect(find.text('Evento do dia'), findsOneWidget);
    expect(find.text('Evento de outro dia'), findsOneWidget);
  });

  testWidgets('combines the day and type filters', (WidgetTester tester) async {
    final repository = _FakeEventRepository()
      ..eventsByAnimal['animal-1'] = [
        _event(
          'event-saude',
          'animal-1',
          type: 'Saúde',
          description: 'Vacinação',
          eventDate: DateTime(2026, 12, 16, 9),
        ),
        _event(
          'event-nutri',
          'animal-1',
          description: 'Nutrição',
          eventDate: DateTime(2026, 12, 16, 11),
        ),
        _event(
          'event-fora',
          'animal-1',
          type: 'Saúde',
          description: 'Vacinação antiga',
          eventDate: DateTime(2026, 12, 10, 9),
        ),
      ];
    await _pumpScreen(
      tester,
      provider: EventProvider(repository),
      initialDayFilter: DateTime(2026, 12, 16),
    );

    await tester.tap(find.byKey(const Key('chip-type-saude')));
    await tester.pumpAndSettle();

    expect(find.text('Vacinação'), findsOneWidget);
    expect(find.text('Nutrição'), findsNothing);
    expect(find.text('Vacinação antiga'), findsNothing);
  });

  testWidgets('shows "registrado em" only when the event has a createdAt', (
    WidgetTester tester,
  ) async {
    final repository = _FakeEventRepository()
      ..eventsByAnimal['animal-1'] = [
        _event(
          'event-com-registro',
          'animal-1',
          description: 'Com registro',
          eventDate: DateTime(2026, 12, 16, 10),
          createdAt: DateTime(2026, 12, 16, 8, 15),
        ),
        _event(
          'event-sem-registro',
          'animal-1',
          description: 'Sem registro',
          eventDate: DateTime(2026, 11, 2, 10),
        ),
      ];
    await _pumpScreen(tester, provider: EventProvider(repository));

    expect(find.text('registrado em 16/12/2026'), findsOneWidget);
    expect(find.byKey(const Key('event-registered-at')), findsOneWidget);
  });

  testWidgets('enables the FAB and forwards onRegisterRequested', (
    WidgetTester tester,
  ) async {
    var requested = 0;
    final repository = _FakeEventRepository()
      ..eventsByAnimal['animal-1'] = [_event('event-1', 'animal-1')];
    await _pumpScreen(
      tester,
      provider: EventProvider(repository),
      onRegisterRequested: () => requested++,
    );

    final fab = tester.widget<FloatingActionButton>(
      find.byKey(const Key('fab-new-event')),
    );
    expect(fab.onPressed, isNotNull);

    await tester.tap(find.byKey(const Key('fab-new-event')));
    await tester.pumpAndSettle();
    expect(requested, 1);
  });

  testWidgets('keeps the FAB disabled without onRegisterRequested', (
    WidgetTester tester,
  ) async {
    final repository = _FakeEventRepository()
      ..eventsByAnimal['animal-1'] = [_event('event-1', 'animal-1')];
    await _pumpScreen(tester, provider: EventProvider(repository));

    final fab = tester.widget<FloatingActionButton>(
      find.byKey(const Key('fab-new-event')),
    );
    expect(fab.onPressed, isNull);
  });

  testWidgets('shows explicit empty and error event states', (
    WidgetTester tester,
  ) async {
    await _pumpScreen(tester, provider: EventProvider(_FakeEventRepository()));
    expect(find.text('Nenhum evento encontrado.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();

    final errorRepository = _FakeEventRepository()
      ..listFailure = const ApiClientException(
        statusCode: 503,
        message: 'Backend unavailable',
      );
    await _pumpScreen(tester, provider: EventProvider(errorRepository));
    expect(find.text('Backend unavailable'), findsOneWidget);
  });

  testWidgets('hides every event when an active filter matches nothing', (
    WidgetTester tester,
  ) async {
    final repository = _FakeEventRepository()
      ..eventsByAnimal['animal-1'] = [_event('event-1', 'animal-1')];
    await _pumpScreen(tester, provider: EventProvider(repository));

    await tester.tap(find.byKey(const Key('chip-type-saude')));
    await tester.pumpAndSettle();

    expect(find.text('Suplementação'), findsNothing);
    expect(find.text('REGISTRAR EVENTO'), findsNothing);
  });

  testWidgets('the list screen no longer hosts the register form', (
    WidgetTester tester,
  ) async {
    final repository = _FakeEventRepository()
      ..eventsByAnimal['animal-1'] = [_event('event-1', 'animal-1')];
    await _pumpScreen(
      tester,
      provider: EventProvider(repository),
      onRegisterRequested: () {},
    );

    // O registro migrou para a folha modal (T014): nada de formulário inline.
    expect(find.byKey(const Key('event-description')), findsNothing);
    expect(find.byKey(const Key('event-date')), findsNothing);
    expect(find.byKey(const Key('event-type')), findsNothing);
  });

  testWidgets('keeps the success message contract on the sheet flow', (
    WidgetTester tester,
  ) async {
    // O texto de sucesso vive na folha (T014); aqui garantimos que a lista
    // não o exibe por conta própria.
    final repository = _FakeEventRepository()
      ..eventsByAnimal['animal-1'] = [_event('event-1', 'animal-1')];
    await _pumpScreen(tester, provider: EventProvider(repository));

    expect(find.text('Evento registrado com sucesso.'), findsNothing);
  });

  group('event register sheet (mock 11)', () {
    testWidgets('opens without a type, with today and an empty description', (
      WidgetTester tester,
    ) async {
      final repository = _FakeEventRepository()
        ..eventsByAnimal['animal-1'] = [_event('event-1', 'animal-1')];
      await _pumpSheet(tester, provider: EventProvider(repository));

      // Título da folha e os controles do mock 11.
      expect(_inSheet(find.text('Registrar evento')), findsOneWidget);
      expect(find.byKey(const Key('event-type')), findsOneWidget);

      // Nenhum tipo marcado: a escolha é da pessoa (spec 007, FR-007).
      final chips = tester.widgetList<ChoiceChip>(
        _inSheet(find.byType(ChoiceChip)),
      );
      expect(chips, hasLength(5));
      expect(chips.where((chip) => chip.selected), isEmpty);

      // Data padrão: hoje, exibida em dd/MM/yyyy.
      expect(find.byKey(const Key('event-date')), findsOneWidget);
      final today = DateFormat('dd/MM/yyyy').format(DateTime.now());
      expect(find.text(today), findsOneWidget);

      // Descrição presente e vazia.
      expect(find.byKey(const Key('event-description')), findsOneWidget);
      expect(find.text('0/500'), findsOneWidget);
    });

    testWidgets('saves an event dated 01/01/0001 at noon', (
      WidgetTester tester,
    ) async {
      final repository = _FakeEventRepository();
      await _pumpSheet(tester, provider: EventProvider(repository));

      await tester.tap(find.byKey(const Key('event-type-chip-saude')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('event-description')),
        'Registro muito antigo',
      );
      await tester.enterText(find.byKey(const Key('event-date')), '01010001');
      await tester.pump();
      await tester.tap(find.byKey(const Key('event-submit')));
      await tester.pumpAndSettle();

      expect(repository.submittedEvent?.eventDate, DateTime(1, 1, 1, 12));
    });

    testWidgets('saves type, description, future date and createdAt', (
      WidgetTester tester,
    ) async {
      final repository = _FakeEventRepository();
      final provider = EventProvider(repository);
      await _pumpSheet(tester, provider: provider);

      final futureDate = DateUtils.dateOnly(DateTime.now())
          .add(const Duration(days: 5));

      await tester.tap(find.byKey(const Key('event-type-chip-saude')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('event-description')),
        'Vacina contra febre aftosa',
      );
      await _pickDate(tester, futureDate);

      final beforeSubmit = DateTime.now();
      await tester.tap(find.byKey(const Key('event-submit')));
      await tester.pumpAndSettle();
      final afterSubmit = DateTime.now();

      // Folha fechada ao salvar com sucesso.
      expect(find.byType(EventRegisterSheet), findsNothing);

      final submitted = repository.submittedEvent;
      expect(submitted, isNotNull);
      expect(submitted!.animalId, 'animal-1');
      expect(submitted.type, 'Saúde');
      expect(submitted.description, 'Vacina contra febre aftosa');
      expect(DateUtils.dateOnly(submitted.eventDate!), futureDate);

      // `createdAt` é a data de registro (FR-004): agora, não a data do evento.
      final createdAt = submitted.createdAt;
      expect(createdAt, isNotNull);
      expect(createdAt.isBefore(beforeSubmit), isFalse);
      expect(createdAt.isAfter(afterSubmit), isFalse);

      // O novo evento entra na lista via a recarga do provider.
      expect(
        provider.events.map((event) => event.id),
        contains('event-created'),
      );
      expect(find.text('Vacina contra febre aftosa'), findsOneWidget);
    });

    testWidgets('rejects an empty description without calling the repository', (
      WidgetTester tester,
    ) async {
      final repository = _FakeEventRepository();
      await _pumpSheet(tester, provider: EventProvider(repository));

      await tester.tap(find.byKey(const Key('event-submit')));
      await tester.pumpAndSettle();

      expect(find.text('Informe a descrição do evento.'), findsOneWidget);
      expect(repository.submittedEvent, isNull);
      // A folha continua aberta (nada foi salvo).
      expect(find.byType(EventRegisterSheet), findsOneWidget);
    });

    testWidgets('exige o tipo e limpa o erro ao escolher', (tester) async {
      final repository = _FakeEventRepository();
      await _pumpSheet(tester, provider: EventProvider(repository));
      await tester.enterText(
        find.byKey(const Key('event-description')),
        'Casco aparado',
      );
      await tester.tap(find.byKey(const Key('event-submit')));
      await tester.pumpAndSettle();
      expect(find.text('Escolha o tipo do evento.'), findsOneWidget);
      expect(repository.submittedEvent, isNull);

      await tester.tap(find.byKey(const Key('event-type-chip-geral')));
      await tester.pumpAndSettle();
      expect(find.text('Escolha o tipo do evento.'), findsNothing);
      await tester.tap(find.byKey(const Key('event-submit')));
      await tester.pumpAndSettle();
      expect(repository.submittedEvent!.type, 'Geral');
    });

    testWidgets('tocar fora com texto pergunta; sem texto fecha', (
      tester,
    ) async {
      await _pumpSheet(tester, provider: EventProvider(_FakeEventRepository()));
      await tester.enterText(
        find.byKey(const Key('event-description')),
        'Rascunho',
      );
      await tester.tapAt(const Offset(400, 20));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('discard-cancel')));
      await tester.pumpAndSettle();
      expect(find.text('Rascunho'), findsOneWidget);

      await tester.tapAt(const Offset(400, 20));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('discard-confirm')));
      await tester.pumpAndSettle();
      expect(find.byType(EventRegisterSheet), findsNothing);

      await tester.tap(find.byKey(const Key('fab-new-event')));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(400, 20));
      await tester.pumpAndSettle();
      expect(find.byType(EventRegisterSheet), findsNothing);
    });

    testWidgets('CANCELAR closes the sheet without saving', (
      WidgetTester tester,
    ) async {
      final repository = _FakeEventRepository();
      await _pumpSheet(tester, provider: EventProvider(repository));

      await tester.enterText(
        find.byKey(const Key('event-description')),
        'Registro descartado',
      );
      await tester.tap(find.byKey(const Key('event-cancel')));
      await tester.pumpAndSettle();

      expect(repository.submittedEvent, isNull);
      expect(find.byType(EventRegisterSheet), findsNothing);
    });

    testWidgets('clears the list filters after a successful save', (
      WidgetTester tester,
    ) async {
      final repository = _FakeEventRepository();
      final provider = EventProvider(repository);
      await _pumpSheet(tester, provider: provider);

      // Filtro de tipo ativo antes de salvar.
      await tester.tap(find.byKey(const Key('event-cancel')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('chip-type-saude')));
      await tester.pumpAndSettle();
      expect(provider.typeFilter, 'Saúde');

      await tester.tap(find.byKey(const Key('fab-new-event')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('event-type-chip-geral')));
      await tester.enterText(
        find.byKey(const Key('event-description')),
        'Evento novo',
      );
      await tester.tap(find.byKey(const Key('event-submit')));
      await tester.pumpAndSettle();

      // FR-009/contrato: o novo evento precisa aparecer — os filtros da lista
      // são limpos no save.
      expect(provider.typeFilter, isNull);
      expect(provider.dayFilter, isNull);
      expect(find.text('Evento novo'), findsOneWidget);
    });
  });

  test('formats month labels in upper case pt-BR', () {
    final label = DateFormat(
      'MMMM yyyy',
      'pt_BR',
    ).format(DateTime(2026, 12, 16)).toUpperCase();
    expect(label, 'DEZEMBRO 2026');
  });

  testWidgets('mudança de status: texto, autoria e filtro próprio', (
    tester,
  ) async {
    final repository = _FakeEventRepository()
      ..eventsByAnimal['animal-1'] = [
        _event('geral', 'animal-1'),
        Event(
          id: 'status',
          animalId: 'animal-1',
          type: statusEventType,
          description: '',
          eventDate: DateTime(2026, 12, 17),
          author: bia,
          statusFrom: 'Disponivel',
          statusTo: 'Gravida',
        ),
      ];
    await _pumpScreen(tester, provider: EventProvider(repository));
    expect(find.text('Disponível → Grávida'), findsOneWidget);
    expect(find.text('por Bia'), findsOneWidget);
    expect(find.text('Suplementação'), findsOneWidget);

    await tester.tap(find.byKey(const Key('chip-type-status')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('event-status-change')), findsOneWidget);
    expect(find.text('Suplementação'), findsNothing);
  });

  testWidgets('filtra por quem registrou, junto com o tipo', (tester) async {
    Event by(String id, Author author, String type) => Event(
      id: id,
      animalId: 'animal-1',
      type: type,
      description: 'evento $id',
      eventDate: DateTime(2026, 12, 17),
      author: author,
    );
    final provider = EventProvider(
      _FakeEventRepository()
        ..eventsByAnimal['animal-1'] = [
          by('a', ana, 'Geral'),
          by('b', bia, 'Geral'),
          by('c', bia, 'Nutricional'),
        ],
    );
    await _pumpScreen(tester, provider: provider);
    expect(find.text('Todas as pessoas'), findsOneWidget);

    await tester.tapKey('events-person-filter');
    await tester.tap(find.text('Bia').last);
    await tester.pumpAndSettle();
    expect(find.text('evento a'), findsNothing);
    expect(find.text('evento b'), findsOneWidget);

    await tester.tapKey('chip-type-nutricional');
    expect(find.text('evento b'), findsNothing);
    expect(find.text('evento c'), findsOneWidget);
  });

  testWidgets('sem outra pessoa, não oferece o filtro de pessoas', (
    tester,
  ) async {
    final repository = _FakeEventRepository()
      ..eventsByAnimal['animal-1'] = [_event('geral', 'animal-1')];
    await _pumpScreen(tester, provider: EventProvider(repository));
    expect(find.byKey(const Key('events-person-filter')), findsNothing);
  });

  testWidgets('o registro manual não oferece o tipo Status', (tester) async {
    await _pumpSheet(tester, provider: EventProvider(_FakeEventRepository()));
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Status'),
      ),
      findsNothing,
    );
  });
}
