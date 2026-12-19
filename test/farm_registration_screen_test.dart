import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/screens/farm_registration_screen.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';

import 'support/auth_test_doubles.dart';

/// T012 — Etapa 2 do cadastro (farm_registration_screen.dart).
///
/// Contrato: contracts/ui-keys.md — `farm-stage`, `farm-created-user`,
/// `farm-name`, `farm-description-counter`, `farm-submit`.
void main() {
  testWidgets('exibe a etapa 2, o usuário criado e o contador de descrição', (
    tester,
  ) async {
    final harness = AuthTestHarness();
    await harness.loadInitial();

    await tester.pumpWidget(
      MaterialApp(
        theme: VetPlusTheme.light,
        home: FarmRegistrationScreen(
          dependencies: harness.dependencies,
          userName: 'Ana',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('farm-stage')), findsOneWidget);
    expect(find.text('Etapa 2 de 2'), findsOneWidget);
    expect(find.byKey(const Key('farm-name')), findsOneWidget);
    expect(find.byKey(const Key('farm-created-user')), findsOneWidget);
    expect(find.text('Usuário criado: Ana'), findsOneWidget);
    expect(find.byKey(const Key('farm-description-counter')), findsOneWidget);
    expect(find.text('0/500'), findsOneWidget);
  });

  testWidgets('não finaliza com nome vazio', (tester) async {
    final harness = AuthTestHarness();
    await harness.loadInitial();

    await tester.pumpWidget(
      MaterialApp(
        theme: VetPlusTheme.light,
        home: FarmRegistrationScreen(
          dependencies: harness.dependencies,
          userName: 'Ana',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('farm-submit')).first);
    await tester.pumpAndSettle();

    // A validação impede o cadastro: nenhuma fazenda foi criada.
    expect(harness.fakeFarms.farms, isEmpty);
    expect(harness.fakeSession.active, isFalse);
  });

  testWidgets('cria a fazenda do perfil ao finalizar', (tester) async {
    final harness = AuthTestHarness();
    await harness.loadInitial();

    await tester.pumpWidget(
      MaterialApp(
        theme: VetPlusTheme.light,
        home: FarmRegistrationScreen(
          dependencies: harness.dependencies,
          userName: 'Ana',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('farm-name')),
      'Fazenda Boa Vista',
    );
    await tester.enterText(
      find.byKey(const Key('farm-description')),
      'Gado leiteiro.',
    );
    await tester.pump();

    expect(find.text('14/500'), findsOneWidget);

    await tester.tap(find.byKey(const Key('farm-submit')).first);
    await tester.pumpAndSettle();

    expect(harness.fakeFarms.farms, hasLength(1));
    final farm = harness.fakeFarms.farms.single;
    expect(farm.ownerProfileId, 'p1');
    expect(farm.name, 'Fazenda Boa Vista');
    expect(harness.fakeSession.active, isTrue);
  });
}
