import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/app_robot.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('cadastra conta e animal, bloqueia e entra de novo', (
    tester,
  ) async {
    const password = 'Senha123';
    await startCleanApp(tester);

    await tester.tapKey('home-cadastrar');
    await tester.typeIn('registration-name', 'Ana Teste');
    await tester.typeIn('registration-email', 'ana@example.com');
    await tester.typeIn('registration-password', password);
    await tester.typeIn('registration-confirm-password', password);
    await tester.typeIn('registration-recovery-word', 'girassol');
    await tester.tapOn(find.text('CONTINUAR'));

    await tester.typeIn('farm-name', 'Fazenda Teste');
    await tester.tapKey('farm-submit');

    await tester.tapKey('async-state-empty-action');
    await tester.typeIn('animal-name', 'Mimosa');
    await tester.typeIn('animal-ear-tag', 'br-001');
    await tester.tapKey('animal-birth-date-calendar');
    await tester.tapOn(find.text('OK'));
    await tester.tapKey('breed-selector');
    // O menu aberto repete o texto do campo; o item é o último.
    await tester.tapOn(find.text('Holandesa').last);
    await tester.tapKey('animal-submit');

    await tester.waitFor(find.byKey(const Key('fab-new-animal')));
    expect(find.text('Mimosa'), findsOneWidget);
    expect(find.text('1 animal'), findsOneWidget);

    await tester.tapKey('profile-open');
    await tester.tapKey('profile-block-app');
    await tester.waitFor(find.text('Olá, Ana Teste'));

    await tester.tapKey('home-enter');
    await tester.typeIn('login-password', 'Errada123');
    await tester.tapKey('login-submit');
    await tester.waitFor(find.byKey(const Key('login-error')));

    await tester.typeIn('login-password', password);
    await tester.tapKey('login-submit');
    await tester.waitFor(find.text('Mimosa'));
    expect(find.text('1 animal'), findsOneWidget);
  });
}
