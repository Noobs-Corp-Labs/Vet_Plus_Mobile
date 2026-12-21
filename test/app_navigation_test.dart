import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';
import 'package:vet_plus/routes/app_navigation.dart';

void main() {
  testWidgets('resetTo descarta toda a pilha anterior', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: VetPlusTheme.light, home: const Text('inicio')),
    );
    AppNavigation.push(
      tester.element(find.text('inicio')),
      const Text('login'),
    );
    await tester.pumpAndSettle();

    final context = tester.element(find.text('login'));
    AppNavigation.resetTo(context, const Text('lista'));
    await tester.pumpAndSettle();

    final lista = tester.element(find.text('lista'));
    expect(Navigator.of(lista).canPop(), isFalse);
    expect(find.text('inicio', skipOffstage: false), findsNothing);
  });
}
