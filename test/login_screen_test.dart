import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/models/auth_state.dart';
import 'package:vet_plus/models/farm.dart';
import 'package:vet_plus/services/auth_service.dart';
import 'package:vet_plus/services/password_hasher.dart';
import 'package:vet_plus/screens/login_screen.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';

import 'support/auth_test_doubles.dart';

/// T020 — Tela de login (login_screen.dart).
///
/// Contrato: contracts/ui-keys.md — `login-password`, `login-submit`,
/// `login-error`; a mensagem de erro vem de `SessionController.login`
/// ("Senha incorreta.").
void main() {
  const hasher = PasswordHasher();

  /// Credenciais com a senha [expected] já "hasheada" pelo mesmo hasher que o
  /// `AuthService` usará para verificar. Iterações baixas (1000) de propósito:
  /// o verify respeita as iterações do segredo armazenado, e 600k rodando
  /// dentro do widget test travava o isolate por ~1s de CPU real por operação.
  Future<StoredCredentials?> credentialsFor(String expected) async {
    return StoredCredentials(
      password: await hasher.hash(expected, iterations: 1000),
      recovery: null,
    );
  }

  testWidgets('alterna a visibilidade da senha', (tester) async {
    final harness = AuthTestHarness(
      credentials: (_) async => const StoredCredentials(
        password: null,
        recovery: null,
      ),
    );
    await harness.loadInitial();

    await tester.pumpWidget(
      MaterialApp(
        theme: VetPlusTheme.light,
        home: LoginScreen(dependencies: harness.dependencies),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login-password')), findsOneWidget);
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);

    await tester.tap(find.byIcon(Icons.visibility_outlined));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
  });

  testWidgets('senha incorreta exibe a mensagem e permanece na tela', (
    tester,
  ) async {
    late final StoredCredentials correct;
    final harness = AuthTestHarness(
      credentials: (_) async => correct,
    );
    correct = (await credentialsFor('Correta123'))!;
    await harness.loadInitial();

    await tester.pumpWidget(
      MaterialApp(
        theme: VetPlusTheme.light,
        home: LoginScreen(dependencies: harness.dependencies),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('login-password')),
      'Errada123',
    );
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('Senha incorreta.', findRichText: true), findsOneWidget);
    expect(find.byKey(const Key('login-submit')), findsOneWidget);
  });

  testWidgets('senha correta autentica e ativa a sessão', (tester) async {
    late final StoredCredentials correct;
    final harness = AuthTestHarness(
      credentials: (_) async => correct,
    );
    correct = (await credentialsFor('Correta123'))!;
    // Perfil semeado com fazenda: o `loadInitial` pós-login só classifica
    // `autenticado` quando a fazenda existe (senão vira `etapa2Pendente`).
    harness.fakeFarms.farms.add(
      Farm(
        id: 'f1',
        name: 'Fazenda Boa Vista',
        ownerProfileId: harness.fakeUsers.createdId,
      ),
    );
    await harness.loadInitial();

    await tester.pumpWidget(
      MaterialApp(
        theme: VetPlusTheme.light,
        home: LoginScreen(dependencies: harness.dependencies),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('login-password')),
      'Correta123',
    );
    await tester.tap(find.byKey(const Key('login-submit')));
    // Crypto async: um pump para iniciar, um com tempo virtual para o futuro
    // do agendamento e settle para drenar as animações — pumpAndSettle sozinho
    // não avança o tempo do resultado do hash.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(harness.fakeSession.active, isTrue);
    expect(harness.controller.status, SessionStatus.autenticado);
  });
}
