import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/password_requirements.dart';
import 'package:vet_plus/screens/define_password_screen.dart';
import 'package:vet_plus/screens/recovery_screen.dart';
import 'package:vet_plus/screens/registration_screen.dart';
import 'package:vet_plus/services/auth_service.dart';
import 'package:vet_plus/services/password_hasher.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';

import 'support/app_pump.dart';
import 'support/auth_test_doubles.dart';

const _keys = [
  'password-requirement-length',
  'password-requirement-digit',
  'password-requirement-upper',
];

/// Quais das três linhas estão atendidas: o ícone muda de forma.
List<bool> _met(WidgetTester tester) => [
  for (final key in _keys)
    find
        .descendant(
          of: find.byKey(Key(key)),
          matching: find.byIcon(Icons.check_circle),
        )
        .evaluate()
        .isNotEmpty,
];

void main() {
  group('PasswordRequirements', () {
    late TextEditingController controller;

    setUp(() => controller = TextEditingController());
    tearDown(() => controller.dispose());

    Future<void> pump(WidgetTester tester) => tester.pumpWidget(
      MaterialApp(
        theme: VetPlusTheme.light,
        home: Scaffold(body: PasswordRequirements(controller: controller)),
      ),
    );

    testWidgets('começa com as três linhas não atendidas', (tester) async {
      await pump(tester);
      expect(find.byKey(const Key('password-requirements')), findsOneWidget);
      expect(find.text('Pelo menos 8 caracteres'), findsOneWidget);
      expect(find.text('Pelo menos 1 número'), findsOneWidget);
      expect(find.text('Pelo menos 1 letra maiúscula'), findsOneWidget);
      expect(_met(tester), [false, false, false]);
    });

    testWidgets('cada linha muda sozinha, em qualquer ordem, e volta', (
      tester,
    ) async {
      await pump(tester);
      for (final (text, expected) in [
        ('abc', [false, false, false]),
        ('A', [false, false, true]),
        ('A1', [false, true, true]),
        ('abcdefgh', [true, false, false]),
        ('abcdefg1', [true, true, false]),
        ('Abcdefg1', [true, true, true]),
        ('Abcdefg', [false, false, true]),
      ]) {
        controller.text = text;
        await tester.pump();
        expect(_met(tester), expected, reason: text);
      }
      controller.clear();
      await tester.pump();
      expect(_met(tester), [false, false, false]);
    });

    testWidgets('o leitor de tela diz o texto e o estado de cada linha', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(tester);
      expect(
        tester.getSemantics(
          find.byKey(const Key('password-requirement-digit')),
        ),
        matchesSemantics(label: 'Pelo menos 1 número', value: 'não atendido'),
      );
      controller.text = 'a1';
      await tester.pump();
      expect(
        tester.getSemantics(
          find.byKey(const Key('password-requirement-digit')),
        ),
        matchesSemantics(label: 'Pelo menos 1 número', value: 'atendido'),
      );
      handle.dispose();
    });

    testWidgets('com fonte a 200% nada é cortado', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: VetPlusTheme.light,
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 640),
              textScaler: TextScaler.linear(2),
            ),
            child: Scaffold(
              body: SingleChildScrollView(
                child: PasswordRequirements(controller: controller),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('nas telas que criam senha', () {
    void expectRequirements(WidgetTester tester) {
      expect(find.byKey(const Key('password-requirements')), findsOneWidget);
      for (final key in _keys) {
        expect(find.byKey(Key(key)), findsOneWidget, reason: key);
      }
      expect(
        find.text('Mínimo de 8 caracteres, com 1 número e 1 letra maiúscula.'),
        findsNothing,
      );
    }

    testWidgets('cadastro', (tester) async {
      final harness = AuthTestHarness();
      await pumpApp(
        tester,
        RegistrationScreen(dependencies: harness.dependencies),
      );
      expectRequirements(tester);
      expect(_met(tester), [false, false, false]);
      await tester.typeIn('registration-password', 'Abcdefg1');
      expect(_met(tester), [true, true, true]);
    });

    testWidgets('definição da migração', (tester) async {
      final harness = AuthTestHarness();
      await pumpApp(
        tester,
        DefinePasswordScreen(dependencies: harness.dependencies),
      );
      expectRequirements(tester);
      await tester.typeIn('migration-password', 'abc');
      expect(_met(tester), [false, false, false]);
      await tester.typeIn('migration-password', 'abcdefg1');
      expect(_met(tester), [true, true, false]);
    });

    testWidgets('redefinição por recuperação', (tester) async {
      const hasher = PasswordHasher();
      final recovery = (await tester.runAsync(
        () => hasher.hash('girassol', iterations: 1000),
      ))!;
      final harness = AuthTestHarness(
        credentials: (_) async => StoredCredentials(recovery: recovery),
      );
      await harness.loadInitial();
      await pumpApp(tester, RecoveryScreen(dependencies: harness.dependencies));
      await tester.typeIn('recovery-word', 'girassol');
      await tester.tap(find.byKey(const Key('recovery-submit')));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)),
      );
      await tester.pumpAndSettle();
      expectRequirements(tester);
      await tester.typeIn('recovery-new-password', 'Abcdefg1');
      expect(_met(tester), [true, true, true]);
    });
  });
}
