import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/models/auth_state.dart';
import 'package:vet_plus/models/farm.dart';
import 'package:vet_plus/screens/local_profile_screen.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';

import 'support/auth_test_doubles.dart';

/// T026 — Bloqueio do app a partir da tela de perfil local
/// (local_profile_screen.dart).
///
/// Contrato: contracts/ui-keys.md — `profile-block-app` (uma ocorrência);
/// ao bloquear, a sessão fica inativa e a Home volta bloqueada
/// (`home-greeting` / 'Olá, Ana').
void main() {
  /// Harness autenticado com a fazenda do perfil já criada.
  Future<AuthTestHarness> authenticatedHarness() async {
    final harness = AuthTestHarness();
    harness.fakeSession
      ..profileId = harness.profileId
      ..active = true;
    await harness.fakeFarms.createFarm(
      const FarmCreate(name: 'Fazenda Boa Vista'),
      harness.profileId,
    );
    await harness.loadInitial();
    return harness;
  }

  void useMobileViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('mostra perfil, fazenda e o botão de bloqueio', (tester) async {
    useMobileViewport(tester);
    final harness = await authenticatedHarness();

    await tester.pumpWidget(
      MaterialApp(
        theme: VetPlusTheme.light,
        home: LocalProfileScreen(dependencies: harness.dependencies),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('ana@fazenda.com'), findsOneWidget);
    expect(find.text('Fazenda Boa Vista'), findsOneWidget);
    expect(find.byKey(const Key('profile-block-app')), findsOneWidget);
  });

  testWidgets('bloquear o app encerra a sessão e volta à home bloqueada', (
    tester,
  ) async {
    useMobileViewport(tester);
    final harness = await authenticatedHarness();

    await tester.pumpWidget(
      MaterialApp(
        theme: VetPlusTheme.light,
        home: LocalProfileScreen(dependencies: harness.dependencies),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('profile-block-app')));
    await tester.pumpAndSettle();

    expect(harness.fakeSession.active, isFalse);
    expect(harness.controller.status, SessionStatus.bloqueado);
    expect(find.byKey(const Key('home-greeting')), findsOneWidget);
    expect(find.text('Olá, Ana'), findsOneWidget);
  });
}
