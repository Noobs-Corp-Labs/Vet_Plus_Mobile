import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';
import 'package:vet_plus/components/breed_selector.dart';
import 'package:vet_plus/models/breed.dart';

Breed _breed(String id, String name, {bool offered = true}) => Breed(
  id: id,
  name: name,
  type: 'Taurina',
  predominantColors: const [],
  temperament: 'Calmo',
  morphology: const {},
  production: const {},
  reproduction: const {},
  adaptation: const {},
  health: const {},
  efficiency: const {},
  offered: offered,
);

void main() {
  testWidgets('shows breed names and returns the selected breed ID', (
    WidgetTester tester,
  ) async {
    String? selectedBreedId;
    await tester.pumpWidget(
      MaterialApp(
        theme: VetPlusTheme.light,
        home: Scaffold(
          body: BreedSelector(
            breeds: [
              _breed('breed-1', 'Holandesa'),
              _breed('breed-2', 'Jersey'),
            ],
            value: null,
            onChanged: (value) => selectedBreedId = value,
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('breed-selector')));
    await tester.pumpAndSettle();

    expect(find.text('Holandesa'), findsOneWidget);
    expect(find.text('Jersey'), findsOneWidget);
    await tester.tap(find.text('Jersey').last);
    await tester.pumpAndSettle();

    expect(selectedBreedId, 'breed-2');
  });

  testWidgets('accepts an empty breed list without selecting a value', (
    WidgetTester tester,
  ) async {
    String? selectedBreedId;
    await tester.pumpWidget(
      MaterialApp(
        theme: VetPlusTheme.light,
        home: Scaffold(
          body: BreedSelector(
            breeds: const [],
            value: null,
            onChanged: (value) => selectedBreedId = value,
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('breed-selector')), findsOneWidget);
    await tester.tap(find.byKey(const Key('breed-selector')));
    await tester.pumpAndSettle();

    expect(selectedBreedId, isNull);
    expect(tester.takeException(), isNull);
  });

  Widget host(List<Breed> breeds, String? value) => MaterialApp(
    theme: VetPlusTheme.light,
    home: Scaffold(
      body: BreedSelector(breeds: breeds, value: value, onChanged: (_) {}),
    ),
  );

  testWidgets('offers only offered breeds, in alphabetical order', (
    tester,
  ) async {
    await tester.pumpWidget(
      host([
        _breed('b', 'Sindi'),
        _breed('r', 'Retirada', offered: false),
        _breed('a', 'Ayrshire'),
        _breed('g', 'Guzerá'),
      ], null),
    );
    await tester.tap(find.byKey(const Key('breed-selector')));
    await tester.pumpAndSettle();

    expect(find.text('Retirada'), findsNothing);
    final tops = [
      for (final name in ['Ayrshire', 'Guzerá', 'Sindi'])
        tester.getTopLeft(find.text(name).last).dy,
    ];
    expect(tops, [...tops]..sort());
  });

  testWidgets('keeps the current breed of an animal even when retired', (
    tester,
  ) async {
    await tester.pumpWidget(
      host([
        _breed('a', 'Ayrshire'),
        _breed('r', 'Retirada', offered: false),
      ], 'r'),
    );
    await tester.tap(find.byKey(const Key('breed-selector')));
    await tester.pumpAndSettle();

    expect(find.text('Retirada'), findsWidgets);
    expect(find.text('Ayrshire'), findsOneWidget);
  });
}
