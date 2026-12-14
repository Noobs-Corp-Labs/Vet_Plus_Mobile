import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/pages/animal_page.dart';

void main() {
  testWidgets('animal page shows its current list and add dialog', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              size: const Size(800, 1586),
            ),
            child: const AnimalPage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Animal List'), findsOneWidget);
    expect(find.text('Bella'), findsOneWidget);
    expect(find.text('Puppy'), findsOneWidget);
    expect(find.text('Leia'), findsOneWidget);
    expect(find.text('Ragnar'), findsOneWidget);

    final addButton = find.byTooltip('Increment');
    expect(addButton, findsOneWidget);
    await tester.tap(addButton);
    await tester.pumpAndSettle();

    expect(find.text('New Animal'), findsOneWidget);
    expect(find.text('Added New Animal'), findsOneWidget);
    expect(find.text('Aceitar'), findsOneWidget);
  });
}
