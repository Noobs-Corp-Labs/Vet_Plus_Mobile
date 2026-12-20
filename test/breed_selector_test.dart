import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';
import 'package:vet_plus/components/breed_selector.dart';
import 'package:vet_plus/models/breed.dart';

Breed _breed(String id, String name) => Breed(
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
}
