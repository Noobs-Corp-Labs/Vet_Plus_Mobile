import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';
import 'package:vet_plus/models/auth_state.dart';
import 'package:vet_plus/models/user.dart';
import 'package:vet_plus/screens/farm_registration_screen.dart';
import 'package:vet_plus/screens/registration_screen.dart';

import 'support/auth_test_doubles.dart';

/// Conta os segredos que chegam ao repositório sem vazar o texto puro.
class _SecretCapture {
  _SecretCapture(this.harness);

  final AuthTestHarness harness;

  HashedSecret? get password => harness.fakeUsers.lastPassword;
  HashedSecret? get recovery => harness.fakeUsers.lastRecovery;
}

Future<void> _pumpRegistration(
  WidgetTester tester,
  AuthTestHarness harness,
) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: VetPlusTheme.light,
      home: RegistrationScreen(dependencies: harness.dependencies),
    ),
  );
}

Future<void> _enterValidStage1(WidgetTester tester) async {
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
  await tester.enterText(
    find.byKey(const Key('registration-recovery-word')),
    'Recov3rX',
  );
}

/// Decodifica o hash base64 e devolve o texto bruto gravado no documento.
String _decodedHash(HashedSecret secret) =>
    utf8.decode(base64Decode(secret.base64Hash), allowMalformed: true);

void main() {
  testWidgets('submits valid stage 1 and advances to farm registration', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final harness = AuthTestHarness(profiles: const <UserResponse>[]);
    await harness.loadInitial();
    expect(harness.controller.status, SessionStatus.semUsuario);

    await _pumpRegistration(tester, harness);
    await _enterValidStage1(tester);
    await tester.tap(find.text('CONTINUAR'));
    await tester.pumpAndSettle();

    expect(find.byType(FarmRegistrationScreen), findsOneWidget);

    final capture = _SecretCapture(harness);
    expect(harness.fakeUsers.lastRegistration, isNotNull);
    expect(harness.fakeUsers.lastRegistration!.name, 'Ana Silva');
    expect(harness.fakeUsers.lastRegistration!.email, 'ana@example.com');

    final password = capture.password;
    expect(password, isNotNull);
    expect(password!.base64Hash, isNotEmpty);
    // Nenhum campo gravado pode conter a senha em texto puro.
    expect(_decodedHash(password), isNot(contains('GoodPass1')));
    expect(password.base64Salt, isNotEmpty);

    final recovery = capture.recovery;
    expect(recovery, isNotNull);
    expect(recovery!.base64Hash, isNotEmpty);
    expect(_decodedHash(recovery), isNot(contains('Recov3rX')));
  });

  testWidgets('validates required fields', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final harness = AuthTestHarness(profiles: const <UserResponse>[]);
    await harness.loadInitial();

    await _pumpRegistration(tester, harness);
    await tester.tap(find.text('CONTINUAR'));
    await tester.pump();

    expect(
      find.text('O nome deve ter entre 2 e 50 caracteres.'),
      findsOneWidget,
    );
    expect(find.text('Informe um email válido.'), findsOneWidget);
    // Cada campo tem regra e mensagem próprias.
    expect(
      find.text('A senha deve ter pelo menos 8 caracteres.'),
      findsOneWidget,
    );
    expect(
      find.text('A palavra de recuperação deve ter de 4 a 50 caracteres.'),
      findsOneWidget,
    );
    expect(find.text('Confirme sua senha.'), findsOneWidget);

    // Continua na etapa 1 e nada foi gravado.
    expect(find.byKey(const Key('registration-stage')), findsOneWidget);
    expect(find.byType(FarmRegistrationScreen), findsNothing);
    expect(harness.fakeUsers.lastRegistration, isNull);
  });
}
