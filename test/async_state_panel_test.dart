import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/async_state_panel.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';

Widget _host(Widget child) => MaterialApp(
  theme: VetPlusTheme.light,
  home: Scaffold(body: child),
);

void main() {
  group('AsyncStatePanel', () {
    testWidgets('loading keeps the CircularProgressIndicator', (tester) async {
      await tester.pumpWidget(
        _host(
          const AsyncStatePanel(
            state: AsyncStatePanelState.loading,
            message: 'Carregando animais...',
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Carregando animais...'), findsOneWidget);
      // O esqueleto não aparece no estado de carregando.
      expect(find.byKey(const Key('async-state-skeleton')), findsNothing);
    });

    testWidgets('skeleton renders skeletonCount static cards, no spinner', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          const AsyncStatePanel(
            state: AsyncStatePanelState.skeleton,
            skeletonCount: 2,
          ),
        ),
      );

      expect(find.byKey(const Key('async-state-skeleton')), findsOneWidget);
      expect(find.byKey(const Key('async-state-skeleton-0')), findsOneWidget);
      expect(find.byKey(const Key('async-state-skeleton-1')), findsOneWidget);
      expect(find.byKey(const Key('async-state-skeleton-2')), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('skeleton does not animate', (tester) async {
      await tester.pumpWidget(
        _host(const AsyncStatePanel(state: AsyncStatePanelState.skeleton)),
      );

      // FR-014: nenhuma animação contínua — a árvore assenta e não repinta
      // num frame seguinte.
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('empty renders title, message and action; tap invokes it', (
      tester,
    ) async {
      var tapped = 0;

      await tester.pumpWidget(
        _host(
          AsyncStatePanel(
            state: AsyncStatePanelState.empty,
            emptyTitle: 'Nenhum animal cadastrado.',
            message: 'Cadastre o primeiro animal para começar.',
            emptyActionLabel: 'Cadastrar animal',
            onEmptyAction: () => tapped++,
          ),
        ),
      );

      expect(find.byKey(const Key('async-state-empty')), findsOneWidget);
      expect(find.text('Nenhum animal cadastrado.'), findsOneWidget);
      expect(
        find.text('Cadastre o primeiro animal para começar.'),
        findsOneWidget,
      );

      final action = find.byKey(const Key('async-state-empty-action'));
      expect(action, findsOneWidget);
      expect(find.text('Cadastrar animal'), findsOneWidget);
      expect(find.byIcon(Icons.inventory_2_outlined), findsOneWidget);

      await tester.tap(action);
      await tester.pump();

      expect(tapped, 1);
    });

    testWidgets('empty without action label renders no action button', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          const AsyncStatePanel(
            state: AsyncStatePanelState.empty,
            emptyTitle: 'Nenhum perfil local encontrado.',
            message: 'Nada aqui.',
            // Só o rótulo: sem callback a ação não é oferecida.
            emptyActionLabel: 'Cadastrar',
          ),
        ),
      );

      expect(find.byKey(const Key('async-state-empty')), findsOneWidget);
      expect(find.byKey(const Key('async-state-empty-action')), findsNothing);
      expect(find.text('Cadastrar'), findsNothing);
    });

    testWidgets('error renders title, message, retry; tap invokes onRetry', (
      tester,
    ) async {
      var retries = 0;

      await tester.pumpWidget(
        _host(
          AsyncStatePanel(
            state: AsyncStatePanelState.error,
            message: 'Falha de leitura.',
            onRetry: () => retries++,
          ),
        ),
      );

      expect(find.byKey(const Key('async-state-error')), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      expect(find.text('Não foi possível carregar'), findsOneWidget);
      expect(find.text('Falha de leitura.'), findsOneWidget);

      final retry = find.byKey(const Key('async-state-retry'));
      expect(retry, findsOneWidget);
      expect(find.text('Tentar novamente'), findsOneWidget);

      await tester.tap(retry);
      await tester.pump();

      expect(retries, 1);
    });

    testWidgets('error without onRetry omits the retry button', (tester) async {
      await tester.pumpWidget(
        _host(
          const AsyncStatePanel(
            state: AsyncStatePanelState.error,
            message: 'Falha de leitura.',
          ),
        ),
      );

      expect(find.byKey(const Key('async-state-error')), findsOneWidget);
      expect(find.byKey(const Key('async-state-retry')), findsNothing);
      expect(find.text('Tentar novamente'), findsNothing);
    });

    testWidgets('retrocompatible: state/message/onRetry still render retry', (
      tester,
    ) async {
      // Assinatura usada pela animal_events_screen / local_profile_screen /
      // create_animal_screen antes da extensão.
      await tester.pumpWidget(
        _host(
          AsyncStatePanel(
            state: AsyncStatePanelState.error,
            message: 'x',
            onRetry: () {},
          ),
        ),
      );

      expect(find.text('Tentar novamente'), findsOneWidget);
      expect(find.text('x'), findsOneWidget);
    });
  });
}
