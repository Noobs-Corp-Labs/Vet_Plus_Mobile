import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/main.dart';
import 'package:vet_plus/models/auth_state.dart';
import 'package:vet_plus/models/farm.dart';
import 'package:vet_plus/models/user.dart';

import 'support/auth_test_doubles.dart';

/// Viewport alto o suficiente para o card do hero inteiro em ambos os layouts.
const Size _viewport = Size(800, 1800);

void main() {
  testWidgets('sem usuário: mostra a tela de primeira abertura', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(_viewport);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final harness = AuthTestHarness(profiles: <UserResponse>[]);
    await harness.loadInitial();
    expect(harness.controller.status, SessionStatus.semUsuario);

    await tester.pumpWidget(MyApp(dependencies: harness.dependencies));
    await tester.pumpAndSettle();

    expect(find.text('CADASTRAR'), findsOneWidget);
    // O nome vem do logo, não de um texto repetido.
    expect(find.bySemanticsLabel('Vet Plus'), findsOneWidget);
    expect(find.text('Vet Plus'), findsNothing);
    expect(find.text('ENTRAR'), findsNothing);
  });

  testWidgets('sessão bloqueada: mostra a tela de retorno com o perfil', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(_viewport);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final harness = AuthTestHarness(
      profiles: <UserResponse>[
        const UserResponse(
          id: 'p1',
          email: 'ana@fazenda.com',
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
        description: null,
        ownerProfileId: 'p1',
      ),
    );
    harness.fakeSession.profileId = 'p1';
    harness.fakeSession.active = false;

    await harness.loadInitial();
    expect(harness.controller.status, SessionStatus.bloqueado);

    await tester.pumpWidget(MyApp(dependencies: harness.dependencies));
    await tester.pumpAndSettle();

    expect(find.text('Olá, Ana'), findsOneWidget);
    expect(find.text('Fazenda Boa Vista'), findsOneWidget);
    expect(find.text('ENTRAR'), findsOneWidget);
    expect(find.text('CADASTRAR'), findsNothing);
  });
}
