import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/main.dart';
import 'package:vet_plus/models/user.dart';
import 'package:vet_plus/screens/registration_screen.dart';

import 'support/auth_test_doubles.dart';

void main() {
  testWidgets('home registration action opens the registration form', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final harness = AuthTestHarness(profiles: const <UserResponse>[]);
    await harness.loadInitial();

    await tester.pumpWidget(MyApp(dependencies: harness.dependencies));
    await tester.pumpAndSettle();

    final cadastrar = find.byKey(const Key('home-cadastrar'));
    expect(cadastrar, findsWidgets);
    await tester.tap(cadastrar.first);
    await tester.pumpAndSettle();

    expect(find.byType(RegistrationScreen), findsOneWidget);
    expect(find.byKey(const Key('registration-name')), findsOneWidget);
  });
}
