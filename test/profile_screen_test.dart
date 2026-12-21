import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:vet_plus/models/auth_state.dart';
import 'package:vet_plus/models/farm.dart';
import 'package:vet_plus/models/herd.dart';
import 'package:vet_plus/models/user.dart';
import 'package:vet_plus/providers/auth_provider.dart';
import 'package:vet_plus/repositories/farm_repository.dart';
import 'package:vet_plus/repositories/herd_repository.dart';
import 'package:vet_plus/repositories/local_profile_repository.dart';
import 'package:vet_plus/repositories/vet_plus_repository.dart';
import 'package:vet_plus/screens/animal_list_screen.dart';
import 'package:vet_plus/screens/farm_registration_screen.dart';
import 'package:vet_plus/screens/herd_import_screen.dart';
import 'package:vet_plus/screens/home_screen.dart';
import 'package:vet_plus/screens/profile_screen.dart';
import 'package:vet_plus/services/app_dependencies.dart';
import 'package:vet_plus/services/auth_service.dart';
import 'package:vet_plus/services/local_store_exception.dart';
import 'package:vet_plus/services/password_hasher.dart';
import 'package:vet_plus/services/session_storage.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';
import 'package:vet_plus/utils/date_text.dart';

import 'support/appearance_fakes.dart';
import 'support/app_pump.dart';
import 'support/herd_fakes.dart';
import 'support/herd_samples.dart';

class _FakeUsers implements UserRepository {
  @override
  Future<UserResponse> register(
    UserRegistration registration, {
    required HashedSecret password,
    required HashedSecret recovery,
  }) async {
    throw UnimplementedError();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeProfiles implements LocalProfileRepository {
  _FakeProfiles(this.profiles);

  final List<UserResponse> profiles;

  @override
  Future<List<UserResponse>> listLocalProfiles() async => profiles;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeFarms implements FarmRepository {
  final List<Farm> farms = <Farm>[];

  @override
  Future<Farm> createFarm(FarmCreate farm, Author owner) async {
    throw UnimplementedError();
  }

  @override
  Future<List<Farm>> listFarms(String profileId) async => farms;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSession implements SessionStorage {
  String? profileId;
  bool active = false;

  @override
  Future<SessionState?> read() async {
    final id = profileId;
    if (id == null) {
      return null;
    }
    return SessionState(profileId: id, active: active);
  }

  @override
  Future<void> setActive(String profileId) async {
    this.profileId = profileId;
    active = true;
  }

  @override
  Future<void> setInactive() async {
    active = false;
  }
}

class _ThrowingAnimals implements AnimalRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ThrowingBreeds implements BreedRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ThrowingEvents implements EventRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ThrowingStatuses implements AnimalStatusRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

UserResponse _profile({DateTime? createdAt}) {
  return UserResponse(
    id: 'p1',
    email: 'ana@example.com',
    name: 'Ana',
    isActive: true,
    isAdmin: false,
    createdAt: createdAt?.toIso8601String(),
    hasPassword: true,
  );
}

AppDependencies _buildHarness({
  required DateTime Function() now,
  required List<UserResponse> profiles,
  required _FakeFarms farms,
  required _FakeSession session,
}) {
  final users = _FakeUsers();
  const hasher = PasswordHasher();
  final authService = AuthService(
    users: users,
    profiles: _FakeProfiles(profiles),
    farms: farms,
    session: session,
    hasher: hasher,
  );
  final controller = SessionController(
    authService: authService,
    hasher: hasher,
    now: now,
  );
  final dependencies = AppDependencies(
    users: users,
    animals: _ThrowingAnimals(),
    breeds: _ThrowingBreeds(),
    events: _ThrowingEvents(),
    farms: farms,
    localProfiles: _FakeProfiles(profiles),
    animalStatuses: _ThrowingStatuses(),
    auth: controller,
    appearance: fakeAppearance(),
  );
  return dependencies;
}

void main() {
  setUpAll(() {
    PackageInfo.setMockInitialValues(
      appName: 'vet_plus',
      packageName: 'br.com.vetplus',
      version: '0.0.3',
      buildNumber: '3',
      buildSignature: '',
    );
  });

  testWidgets('exibe o perfil completo do mock 12', (tester) async {
    final farms = _FakeFarms()
      ..farms.add(
        const Farm(
          id: 'f1',
          name: 'Fazenda Boa Vista',
          description: 'Gado leiteiro.',
          ownerProfileId: 'p1',
        ),
      );
    final session = _FakeSession();
    final dependencies = _buildHarness(
      now: () => DateTime(2026, 12, 19),
      profiles: [_profile(createdAt: DateTime(2025, 3, 10, 9))],
      farms: farms,
      session: session,
    );

    await dependencies.auth.loadInitial();

    await tester.binding.setSurfaceSize(const Size(800, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: VetPlusTheme.light,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('pt', 'BR')],
        locale: const Locale('pt', 'BR'),
        home: ProfileScreen(dependencies: dependencies),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('ana@example.com'), findsOneWidget);
    expect(find.byKey(const Key('profile-created-at')), findsOneWidget);
    expect(find.textContaining('10/03/2025'), findsOneWidget);
    expect(find.byKey(const Key('profile-version')), findsOneWidget);
    expect(find.text('Versão 0.0.3'), findsOneWidget);
    expect(find.byKey(const Key('profile-block-app')), findsOneWidget);
  });

  testWidgets('omite a criação da conta quando o perfil não tem a data', (
    tester,
  ) async {
    final dependencies = _buildHarness(
      now: () => DateTime(2026, 12, 19),
      profiles: [_profile()],
      farms: _FakeFarms()
        ..farms.add(
          const Farm(id: 'f1', name: 'Fazenda Boa Vista', ownerProfileId: 'p1'),
        ),
      session: _FakeSession(),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: VetPlusTheme.light,
        home: ProfileScreen(dependencies: dependencies),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('profile-created-at')), findsNothing);
  });

  testWidgets('BLOQUEAR APP encerra a sessão e volta à tela de retorno', (
    tester,
  ) async {
    final farms = _FakeFarms()
      ..farms.add(
        const Farm(id: 'f1', name: 'Fazenda Boa Vista', ownerProfileId: 'p1'),
      );
    final session = _FakeSession()..profileId = 'p1';
    final dependencies = _buildHarness(
      now: () => DateTime(2026, 12, 19),
      profiles: [_profile(createdAt: DateTime(2025, 3, 10, 9))],
      farms: farms,
      session: session,
    );
    final controller = dependencies.auth;

    await tester.binding.setSurfaceSize(const Size(800, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: VetPlusTheme.light,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('pt', 'BR')],
        locale: const Locale('pt', 'BR'),
        home: ProfileScreen(dependencies: dependencies),
      ),
    );
    await controller.loadInitial();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('profile-block-app')));
    await tester.pumpAndSettle();

    expect(session.active, isFalse);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Olá, Ana'), findsOneWidget);
  });

  group('fazendas', () {
    late HerdTestHarness harness;

    setUp(() async {
      harness = HerdTestHarness();
      harness.auth.fakeFarms.farms.add(boaVista);
      await harness.dependencies.auth.loadInitial();
    });

    UndoableImport import(DateTime at, {bool addedFarm = false}) =>
        UndoableImport(
          farmId: boaVista.id,
          importedAt: at,
          addedFarm: addedFarm,
        );

    Future<void> pump(WidgetTester tester) =>
        pumpApp(tester, ProfileScreen(dependencies: harness.dependencies));

    testWidgets('nunca exportado, depois mostra a data', (tester) async {
      harness.repository.snapshot = FakeDevice('ra', ana).snapshot;
      await pump(tester);
      expect(find.text('Nunca exportada'), findsOneWidget);
      expect(find.byKey(const Key('profile-undo-import')), findsNothing);

      await tester.tapKey('farm-export-fazenda1');
      await tester.typeIn('export-password', 'senha-longa');
      await tester.typeIn('export-password-confirm', 'senha-longa');
      await tester.tapKey('export-save');
      expect(
        find.text('Última exportação em ${dayText(DateTime.now())}'),
        findsOneWidget,
      );
    });

    testWidgets('desfazer pede confirmação', (tester) async {
      harness.repository.undoable = import(DateTime(2026, 12, 19, 9, 5));
      await pump(tester);
      await tester.tapKey('profile-undo-import');
      expect(
        find.text(
          '"Fazenda Boa Vista" volta a ser como era antes da '
          'importação de 19/12/2026 às 09:05.',
        ),
        findsOneWidget,
      );
      await tester.tapKey('undo-cancel');
      expect(harness.repository.undoCount, 0);

      await tester.tapKey('profile-undo-import');
      await tester.tapKey('undo-confirm');
      expect(harness.repository.undoCount, 1);
      expect(find.byType(AnimalListScreen), findsOneWidget);
    });

    testWidgets('desfazer a recuperação volta ao cadastro da fazenda', (
      tester,
    ) async {
      harness.repository
        ..undoable = import(DateTime(2026, 12, 19), addedFarm: true)
        ..onChange = harness.auth.fakeFarms.farms.clear;
      await pump(tester);
      await tester.tapKey('profile-undo-import');
      await tester.tapKey('undo-confirm');
      expect(find.byType(FarmRegistrationScreen), findsOneWidget);
      expect(find.byKey(const Key('farm-import')), findsOneWidget);
    });

    testWidgets('falha ao desfazer aparece no perfil', (tester) async {
      harness.repository
        ..undoable = import(DateTime(2026, 12, 19), addedFarm: true)
        ..failure = const LocalStoreException('Não deu.');
      await pump(tester);
      await tester.tapKey('profile-undo-import');
      await tester.tapKey('undo-confirm');
      expect(find.text('Não deu.'), findsOneWidget);
    });

    testWidgets('cada fazenda mostra seus dados e quem a criou', (
      tester,
    ) async {
      harness.repository.overviews = [
        const FarmOverview(farm: boaVista, animalCount: 12),
        FarmOverview(
          farm: const Farm(
            id: 'fazenda2',
            name: 'Sítio Aurora',
            description: 'Gado de corte.',
            ownerProfileId: 'p1',
          ),
          animalCount: 1,
          lastExportAt: DateTime(2026, 12, 1),
        ),
      ];
      await pump(tester);
      expect(textIn('farm-card-fazenda1', '12 animais'), findsOneWidget);
      expect(textIn('farm-card-fazenda1', 'Criada por Ana'), findsOneWidget);
      expect(textIn('farm-card-fazenda1', 'Nunca exportada'), findsOneWidget);
      expect(textIn('farm-card-fazenda2', 'Gado de corte.'), findsOneWidget);
      expect(textIn('farm-card-fazenda2', '1 animal'), findsOneWidget);
      expect(
        textIn('farm-card-fazenda2', 'Criada por: Não informado'),
        findsOneWidget,
      );
      expect(
        textIn('farm-card-fazenda2', 'Última exportação em 01/12/2026'),
        findsOneWidget,
      );
    });

    testWidgets('falha ao ler as fazendas permite tentar de novo', (
      tester,
    ) async {
      harness.repository.failsToList = true;
      await pump(tester);
      expect(find.byKey(const Key('profile-farms-error')), findsOneWidget);
      harness.repository.failsToList = false;
      await tester.tapKey('profile-farms-retry');
      expect(find.byKey(const Key('farm-card-fazenda1')), findsOneWidget);
    });

    testWidgets('remover pede duas confirmações e a palavra', (tester) async {
      await pump(tester);
      await tester.tapKey('farm-remove-fazenda1');
      expect(find.textContaining('Tem certeza? Ela tem 12 animais'), findsOne);
      expect(find.textContaining('nunca foi exportada'), findsOne);
      await tester.tapKey('farm-remove-cancel');

      await tester.tapKey('farm-remove-fazenda1');
      await tester.tapKey('farm-remove-continue');
      TextButton confirm() =>
          tester.widget(find.byKey(const Key('farm-delete-confirm')));
      expect(confirm().onPressed, isNull);
      await tester.typeIn('farm-delete-word', 'apagar');
      expect(confirm().onPressed, isNull);
      await tester.typeIn('farm-delete-word', ' deletar ');
      expect(confirm().onPressed, isNotNull);
      await tester.tapKey('farm-delete-cancel');
      expect(harness.repository.removed, isEmpty);

      await tester.tapKey('farm-remove-fazenda1');
      await tester.tapKey('farm-remove-continue');
      await tester.typeIn('farm-delete-word', 'Deletar');
      await tester.tapKey('farm-delete-confirm');
      expect(harness.repository.removed, ['fazenda1']);
      expect(find.byType(AnimalListScreen), findsOneWidget);
      expect(find.text('Fazenda removida deste aparelho.'), findsOneWidget);
    });

    testWidgets('sem nenhuma fazenda, volta ao cadastro dela', (tester) async {
      harness.repository.onChange = harness.auth.fakeFarms.farms.clear;
      await pump(tester);
      await tester.tapKey('farm-remove-fazenda1');
      await tester.tapKey('farm-remove-continue');
      await tester.typeIn('farm-delete-word', 'DELETAR');
      await tester.tapKey('farm-delete-confirm');
      expect(find.byType(FarmRegistrationScreen), findsOneWidget);
      expect(find.byKey(const Key('farm-stage')), findsOneWidget);
    });

    testWidgets('cadastra outra fazenda e volta à lista', (tester) async {
      await pump(tester);
      await tester.tapKey('profile-add-farm');
      expect(find.text('Cadastrar outra fazenda'), findsOneWidget);
      expect(find.byKey(const Key('farm-stage')), findsNothing);
      expect(find.byKey(const Key('farm-import')), findsNothing);

      await tester.typeIn('farm-name', 'Sítio Aurora');
      await tester.tapKey('farm-submit');
      expect(find.byType(AnimalListScreen), findsOneWidget);
      expect(harness.auth.fakeFarms.farms, hasLength(2));
      expect(harness.auth.fakeFarms.farms.last.createdBy?.name, 'Ana');
      expect(find.text('Todas as fazendas'), findsOneWidget);
    });

    testWidgets('a aparência é gravada no toque', (tester) async {
      await pump(tester);
      final appearance = harness.dependencies.appearance;
      expect(appearance.mode, ThemeMode.system);
      await tester.tapKey('profile-theme-dark');
      expect(appearance.mode, ThemeMode.dark);
      expect(find.byKey(const Key('profile-theme-error')), findsNothing);
    });

    testWidgets('falha ao gravar a aparência volta e avisa', (tester) async {
      harness.auth.themePreferences.fails = true;
      await pump(tester);
      await tester.tapKey('profile-theme-dark');
      // A gravação segue fora do relógio simulado do teste.
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(harness.dependencies.appearance.mode, ThemeMode.system);
      expect(
        find.text('Não foi possível salvar a aparência. Tente de novo.'),
        findsOneWidget,
      );
    });

    testWidgets('IMPORTAR ARQUIVO abre a importação', (tester) async {
      await pump(tester);
      await tester.tapKey('profile-import');
      expect(find.byType(HerdImportScreen), findsOneWidget);
    });
  });
}
