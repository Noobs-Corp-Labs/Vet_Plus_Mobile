import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/main.dart';
import 'package:vet_plus/models/auth_state.dart';
import 'package:vet_plus/models/farm.dart';
import 'package:vet_plus/models/user.dart';
import 'package:vet_plus/screens/home_screen.dart';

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

  group('tema', () {
    late AuthTestHarness harness;

    setUp(() async {
      harness = AuthTestHarness(profiles: <UserResponse>[]);
      await harness.loadInitial();
    });

    void phone(WidgetTester tester, Brightness brightness) {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
    }

    // O controlador nasce no setUp, fora do relógio simulado do teste.
    Future<void> choose(WidgetTester tester, ThemeMode mode) async {
      await tester.runAsync(
        () => harness.dependencies.appearance.choose(mode),
      );
      await tester.pumpAndSettle();
    }

    Brightness shown(WidgetTester tester) =>
        Theme.of(tester.element(find.byType(Scaffold).last)).brightness;

    testWidgets('já abre no tema gravado', (tester) async {
      await tester.binding.setSurfaceSize(_viewport);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      phone(tester, Brightness.light);
      harness.themePreferences.saved = ThemeMode.dark;
      await harness.dependencies.appearance.load();

      await tester.pumpWidget(MyApp(dependencies: harness.dependencies));
      expect(shown(tester), Brightness.dark);
    });

    testWidgets('Sistema acompanha o celular; Claro não', (tester) async {
      await tester.binding.setSurfaceSize(_viewport);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      phone(tester, Brightness.light);
      await tester.pumpWidget(MyApp(dependencies: harness.dependencies));
      expect(shown(tester), Brightness.light);

      phone(tester, Brightness.dark);
      await tester.pumpAndSettle();
      expect(shown(tester), Brightness.dark);

      await choose(tester, ThemeMode.light);
      expect(shown(tester), Brightness.light);
    });

    testWidgets('trocar mantém a tela, os campos e os erros', (tester) async {
      await tester.binding.setSurfaceSize(_viewport);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      phone(tester, Brightness.light);
      await tester.pumpWidget(MyApp(dependencies: harness.dependencies));
      await tester.pumpAndSettle();
      await tester.tap(find.text('CADASTRAR'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText).first, 'Ana Souza');
      await tester.tap(find.text('CONTINUAR'));
      await tester.pumpAndSettle();
      int errors() => tester
          .stateList<FormFieldState<dynamic>>(find.byType(TextFormField))
          .where((field) => field.hasError)
          .length;
      final before = errors();
      expect(before, greaterThan(0));

      await choose(tester, ThemeMode.dark);
      expect(shown(tester), Brightness.dark);
      expect(find.text('Ana Souza'), findsOneWidget);
      expect(errors(), before);
    });

    testWidgets('a tela inicial não é recriada', (tester) async {
      await tester.binding.setSurfaceSize(_viewport);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(MyApp(dependencies: harness.dependencies));
      await tester.pumpAndSettle();
      final home = tester.widget(find.byType(HomeScreen));
      await choose(tester, ThemeMode.dark);
      expect(tester.widget(find.byType(HomeScreen)), same(home));
    });

    testWidgets('a tela de erro ao iniciar também respeita', (tester) async {
      await tester.pumpWidget(
        const StartupErrorApp(themeMode: ThemeMode.dark, message: 'Falhou.'),
      );
      expect(shown(tester), Brightness.dark);
      expect(find.text('Falhou.'), findsOneWidget);
    });
  });
}
