import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/models/user.dart';
import 'package:vet_plus/providers/user_registration_provider.dart';
import 'package:vet_plus/repositories/vet_plus_repository.dart';
import 'package:vet_plus/screens/registration_screen.dart';
import 'package:vet_plus/services/api_client.dart';

class _FakeUserRepository implements UserRepository {
  Object? failure;
  UserRegistration? submitted;

  @override
  Future<UserResponse> register(UserRegistration registration) async {
    submitted = registration;
    final error = failure;
    if (error != null) {
      throw error;
    }
    return const UserResponse(
      id: 'user-1',
      email: 'ana@example.com',
      name: 'Ana Silva',
      isActive: true,
      isAdmin: false,
    );
  }
}

Future<void> _pumpRegistration(
  WidgetTester tester,
  _FakeUserRepository repository,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: RegistrationScreen(provider: UserRegistrationProvider(repository)),
    ),
  );
}

Future<void> _enterValidRegistration(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const Key('registration-name')),
    'Ana Silva',
  );
  await tester.enterText(
    find.byKey(const Key('registration-email')),
    'ana@example.com',
  );
  await tester.enterText(
    find.byKey(const Key('registration-password')),
    'GoodPass1',
  );
  await tester.enterText(
    find.byKey(const Key('registration-confirm-password')),
    'GoodPass1',
  );
}

void main() {
  testWidgets('submits valid fields and shows success without logging in', (
    WidgetTester tester,
  ) async {
    final repository = _FakeUserRepository();
    await _pumpRegistration(tester, repository);
    await _enterValidRegistration(tester);
    await tester.tap(find.text('CRIAR CONTA'));
    await tester.pumpAndSettle();

    expect(repository.submitted?.name, 'Ana Silva');
    expect(repository.submitted?.email, 'ana@example.com');
    expect(repository.submitted?.password, 'GoodPass1');
    expect(find.text('Cadastro realizado com sucesso.'), findsOneWidget);
    expect(
      find.text('Acesso demonstrativo; nenhuma sessão foi iniciada.'),
      findsOneWidget,
    );
  });

  testWidgets('shows duplicate email errors from the Backend', (
    WidgetTester tester,
  ) async {
    final repository = _FakeUserRepository()
      ..failure = const ApiClientException(
        statusCode: 400,
        message: 'Email already registered',
      );
    await _pumpRegistration(tester, repository);
    await _enterValidRegistration(tester);
    await tester.tap(find.text('CRIAR CONTA'));
    await tester.pumpAndSettle();

    expect(find.text('Este email já está cadastrado.'), findsOneWidget);
  });

  testWidgets(
    'shows a connection error without claiming registration success',
    (WidgetTester tester) async {
      final repository = _FakeUserRepository()
        ..failure = const SocketException('offline');
      await _pumpRegistration(tester, repository);
      await _enterValidRegistration(tester);
      await tester.tap(find.text('CRIAR CONTA'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Serviço indisponível. Verifique sua conexão e tente novamente.',
        ),
        findsOneWidget,
      );
      expect(find.text('Cadastro realizado com sucesso.'), findsNothing);
    },
  );

  testWidgets('validates required fields, email, password, and confirmation', (
    WidgetTester tester,
  ) async {
    final repository = _FakeUserRepository();
    await _pumpRegistration(tester, repository);

    await tester.tap(find.text('CRIAR CONTA'));
    await tester.pump();
    expect(
      find.text('O nome deve ter entre 2 e 50 caracteres.'),
      findsOneWidget,
    );
    expect(find.text('Informe um email válido.'), findsOneWidget);
    expect(
      find.text('A senha deve ter pelo menos 8 caracteres.'),
      findsOneWidget,
    );
    expect(find.text('Confirme sua senha.'), findsOneWidget);
    expect(repository.submitted, isNull);

    await tester.enterText(
      find.byKey(const Key('registration-name')),
      'Ana Silva',
    );
    await tester.enterText(
      find.byKey(const Key('registration-email')),
      'ana@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('registration-password')),
      'GoodPass1',
    );
    await tester.enterText(
      find.byKey(const Key('registration-confirm-password')),
      'OtherPass1',
    );
    await tester.ensureVisible(find.text('CRIAR CONTA'));
    await tester.tap(find.text('CRIAR CONTA'));
    await tester.pump();

    expect(find.text('As senhas não coincidem.'), findsOneWidget);
    expect(repository.submitted, isNull);
  });
}
