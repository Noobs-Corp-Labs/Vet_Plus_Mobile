import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/models/auth_state.dart';
import 'package:vet_plus/screens/farm_registration_screen.dart';
import 'package:vet_plus/screens/herd_import_screen.dart';
import 'package:vet_plus/screens/home_screen.dart';
import 'package:vet_plus/providers/animal_provider.dart';
import 'package:vet_plus/screens/animal_list_screen.dart';

import 'support/app_pump.dart';
import 'support/herd_fakes.dart';

void main() {
  late HerdTestHarness harness;

  setUp(() => harness = HerdTestHarness());

  Widget home(SessionStatus status) =>
      HomeScreen(dependencies: harness.dependencies, status: status);

  Widget list() => AnimalListScreen(
    provider: AnimalProvider(
      animals: harness.dependencies.animals,
      breeds: harness.dependencies.breeds,
    ),
    dependencies: harness.dependencies,
  );

  testWidgets('bloqueado: o arquivo espera o login', (tester) async {
    harness.files.initial = 'recebido.vtp';
    await harness.services.incoming.start();
    await pumpApp(tester, home(SessionStatus.bloqueado));
    expect(find.byType(HerdImportScreen), findsNothing);
    expect(find.text('Entre para abrir o arquivo recebido.'), findsOneWidget);

    await pumpApp(tester, list());
    expect(find.byType(HerdImportScreen), findsOneWidget);
    expect(find.byKey(const Key('import-password')), findsOneWidget);
    expect(harness.services.incoming.isWaiting, isFalse);
  });

  testWidgets('sem usuário: o arquivo abre na etapa da fazenda', (
    tester,
  ) async {
    await harness.services.incoming.start();
    await pumpApp(tester, home(SessionStatus.semUsuario));
    expect(find.byKey(const Key('home-incoming-file')), findsNothing);
    harness.files.incomingController.add('recebido.vtp');
    await tester.pumpAndSettle();
    expect(
      find.text('Cadastre-se para abrir o arquivo recebido.'),
      findsOneWidget,
    );

    await pumpApp(
      tester,
      FarmRegistrationScreen(
        dependencies: harness.dependencies,
        userName: 'Ana',
      ),
    );
    expect(find.byType(HerdImportScreen), findsOneWidget);
  });

  testWidgets('com o app aberto, a importação abre por cima', (tester) async {
    await harness.services.incoming.start();
    await pumpApp(tester, list());
    harness.files.incomingController.add('recebido.vtp');
    await tester.pumpAndSettle();
    expect(find.byType(HerdImportScreen), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(AnimalListScreen), findsOneWidget);
  });

  test('um segundo arquivo substitui o que ainda não foi aberto', () async {
    await harness.services.incoming.start();
    harness.files.incomingController
      ..add('primeiro.vtp')
      ..add('segundo.vtp');
    await pumpEventQueue();
    expect(harness.files.discarded, ['primeiro.vtp']);
    expect(harness.services.incoming.take(), 'segundo.vtp');
  });
}
