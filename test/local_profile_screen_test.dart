import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/models/farm.dart';
import 'package:vet_plus/models/user.dart';
import 'package:vet_plus/screens/home_screen.dart';
import 'package:vet_plus/screens/local_profile_screen.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';

import 'support/auth_test_doubles.dart';

/// Monta o perfil 'Ana' com a fazenda 'Fazenda Boa Vista' e sessão carregada.
Future<AuthTestHarness> _loadedHarness() async {
  final harness = AuthTestHarness(
    profiles: <UserResponse>[
      const UserResponse(
        id: 'p1',
        email: 'ana@example.com',
        name: 'Ana',
        isActive: true,
        isAdmin: false,
        hasPassword: true,
      ),
    ],
  );
  harness.fakeFarms.farms.add(
    const Farm(
      id: 'f1',
      name: 'Fazenda Boa Vista',
      description: 'Gado leiteiro.',
      ownerProfileId: 'p1',
    ),
  );
  harness.fakeSession.profileId = 'p1';
  harness.fakeSession.active = true;
  await harness.loadInitial();
  return harness;
}

void main() {
  testWidgets('mostra os dados do perfil e a ação de bloquear', (tester) async {
    final harness = await _loadedHarness();

    await tester.pumpWidget(
      MaterialApp(
        theme: VetPlusTheme.light,
        home: LocalProfileScreen(dependencies: harness.dependencies),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('ana@example.com'), findsOneWidget);
    expect(find.text('Fazenda Boa Vista'), findsOneWidget);
    expect(find.text('Gado leiteiro.'), findsOneWidget);
    expect(find.text('BLOQUEAR APP'), findsOneWidget);
  });

  testWidgets('BLOQUEAR APP encerra a sessão e volta para a tela de retorno', (
    tester,
  ) async {
    final harness = await _loadedHarness();

    await tester.pumpWidget(
      MaterialApp(
        theme: VetPlusTheme.light,
        home: LocalProfileScreen(dependencies: harness.dependencies),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('BLOQUEAR APP'));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Olá, Ana'), findsOneWidget);
    expect(harness.fakeSession.active, isFalse);
  });
}
