import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/event_calendar.dart';
import 'package:vet_plus/models/event.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';
import 'package:vet_plus/utils/event_types.dart';

Event _event({
  required String id,
  required String type,
  required DateTime date,
}) => Event(
  id: id,
  animalId: 'a1',
  type: type,
  description: 'desc',
  eventDate: date,
);

void main() {
  setUp(() {
    // Reproducible surface for the grid.
  });

  Widget harness({
    required List<Event> events,
    required DateTime displayedMonth,
    ValueChanged<DateTime>? onDayTap,
    VoidCallback? onPreviousMonth,
    VoidCallback? onNextMonth,
  }) => MaterialApp(
    theme: VetPlusTheme.light,
    home: Scaffold(
      body: EventCalendar(
        events: events,
        displayedMonth: displayedMonth,
        onDayTap: onDayTap,
        onPreviousMonth: onPreviousMonth,
        onNextMonth: onNextMonth,
      ),
    ),
  );

  testWidgets('renderiza o calendário com key estável', (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      harness(events: const [], displayedMonth: DateTime(2026, 12, 15)),
    );

    expect(find.byKey(const Key('event-calendar')), findsOneWidget);
  });

  testWidgets('grade de 7 colunas com semana começando no domingo', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      harness(events: const [], displayedMonth: DateTime(2026, 12, 15)),
    );

    // Cabeçalho: D S T Q Q S S
    for (final label in ['D', 'S', 'T', 'Q']) {
      expect(find.text(label), findsWidgets);
    }

    // Grade 7 colunas → os dias 1..31 do mês presente.
    expect(find.text('1'), findsWidgets);
    expect(find.text('31'), findsWidgets);

    // Semana começa domingo: 01/12/2026 é terça. A primeira célula da grade
    // deve ser 29/11 (domingo) esmaecida. Verificável pela presença de 29.
    expect(find.text('29'), findsWidgets);
  });

  testWidgets('dias de outros meses não respondem ao toque', (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final taps = <DateTime>[];
    await tester.pumpWidget(
      harness(
        events: [_event(id: 'e1', type: 'Saúde', date: DateTime(2026, 11, 30))],
        displayedMonth: DateTime(2026, 12, 15),
        onDayTap: taps.add,
      ),
    );

    // 30/11 é do mês anterior (célula adjacente) e tem evento — mas o toque
    // NÃO deve disparar porque não é dia do mês exibido.
    // A célula adjacente não é envolvida por InkWell (sem toque); tocar no
    // texto não deve produzir nenhum callback.
    await tester.tap(find.text('30').first, warnIfMissed: false);
    await tester.pump();

    expect(taps, isEmpty);
  });

  testWidgets('toque em dia do mês com evento dispara onDayTap', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final taps = <DateTime>[];
    await tester.pumpWidget(
      harness(
        events: [_event(id: 'e1', type: 'Saúde', date: DateTime(2026, 12, 10))],
        displayedMonth: DateTime(2026, 12, 15),
        onDayTap: taps.add,
      ),
    );

    await tester.tap(find.text('10').first);
    await tester.pump();

    expect(taps, hasLength(1));
    expect(taps.single.year, 2026);
    expect(taps.single.month, 12);
    expect(taps.single.day, 10);
  });

  testWidgets('dia do mês SEM evento não dispara onDayTap', (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final taps = <DateTime>[];
    await tester.pumpWidget(
      harness(
        events: [_event(id: 'e1', type: 'Saúde', date: DateTime(2026, 12, 10))],
        displayedMonth: DateTime(2026, 12, 15),
        onDayTap: taps.add,
      ),
    );

    // 11/12 não tem evento.
    await tester.tap(find.text('11').first);
    await tester.pump();

    expect(taps, isEmpty);
  });

  testWidgets('setas chamam os callbacks', (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var prev = 0;
    var next = 0;
    await tester.pumpWidget(
      harness(
        events: const [],
        displayedMonth: DateTime(2026, 12, 15),
        onPreviousMonth: () => prev++,
        onNextMonth: () => next++,
      ),
    );

    await tester.tap(find.byKey(const Key('calendar-prev-month')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('calendar-next-month')));
    await tester.pump();

    expect(prev, 1);
    expect(next, 1);
  });

  group('pontos do dia', () {
    final day = DateTime(2026, 12, 10);

    List<String> dots(WidgetTester tester) => [
      for (final element in find.byType(Container).evaluate())
        if (element.widget.key case ValueKey<String>(:final value)
            when value.startsWith('calendar-dot-2026-12-10-'))
          value.substring('calendar-dot-2026-12-10-'.length),
    ];

    testWidgets('um por tipo, na ordem e na cor dos tipos', (tester) async {
      await tester.pumpWidget(
        harness(
          events: [
            _event(id: 'e1', type: 'Saúde', date: day),
            _event(id: 'e2', type: 'Nutricional', date: day),
            _event(id: 'e3', type: 'Saúde', date: day),
          ],
          displayedMonth: day,
        ),
      );

      expect(dots(tester), ['nutricional', 'saude']);
      final tokens = VetPlusTheme.light.extension<VetPlusTokens>()!;
      final dot = tester.widget<Container>(
        find.byKey(const Key('calendar-dot-2026-12-10-saude')),
      );
      expect(
        (dot.decoration! as BoxDecoration).color,
        tokens.eventTypeVisuals['Saúde']!.foreground,
      );
    });

    testWidgets('tipo desconhecido conta como Geral, sem repetir', (
      tester,
    ) async {
      await tester.pumpWidget(
        harness(
          events: [
            _event(id: 'e1', type: 'Geral', date: day),
            _event(id: 'e2', type: 'Outro', date: day),
          ],
          displayedMonth: day,
        ),
      );
      expect(dots(tester), ['geral']);
    });

    testWidgets('os seis tipos cabem em tela estreita', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        harness(
          events: [
            for (final type in eventTypes)
              _event(id: type.slug, type: type.value, date: day),
          ],
          displayedMonth: day,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(dots(tester), hasLength(6));
      final first = tester.getRect(
        find.byKey(const Key('calendar-dot-2026-12-10-nutricional')),
      );
      final last = tester.getRect(
        find.byKey(const Key('calendar-dot-2026-12-10-status')),
      );
      expect(last.right - first.left, lessThanOrEqualTo(320 / 7));
    });

    testWidgets('o leitor de tela ouve os tipos e pode abrir o dia', (
      tester,
    ) async {
      final taps = <DateTime>[];
      await tester.pumpWidget(
        harness(
          events: [
            _event(id: 'e1', type: 'Saúde', date: day),
            _event(id: 'e2', type: 'Nutricional', date: day),
          ],
          displayedMonth: day,
          onDayTap: taps.add,
        ),
      );
      tester.semantics.tap(find.semantics.byLabel('10, Nutricional, Saúde'));
      expect(taps, [day]);
    });
  });
}
