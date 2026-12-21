import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/components/animal_summary_card.dart';
import 'package:vet_plus/components/async_state_panel.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/models/breed.dart';
import 'package:vet_plus/models/farm.dart';
import 'package:vet_plus/models/herd.dart';
import 'package:vet_plus/providers/animal_provider.dart';
import 'package:vet_plus/providers/animal_status_provider.dart';
import 'package:vet_plus/repositories/vet_plus_repository.dart';
import 'package:vet_plus/screens/animal_detail_screen.dart';
import 'package:vet_plus/screens/animal_list_screen.dart';
import 'package:vet_plus/screens/create_animal_screen.dart';
import 'package:vet_plus/screens/herd_export_screen.dart';
import 'package:vet_plus/screens/herd_import_screen.dart';
import 'package:vet_plus/screens/login_screen.dart';
import 'package:vet_plus/screens/profile_screen.dart';
import 'package:vet_plus/services/app_update/app_update.dart';
import 'package:vet_plus/theme/vet_plus_theme.dart';

import 'support/app_pump.dart';
import 'support/auth_test_doubles.dart';
import 'support/herd_fakes.dart';
import 'support/herd_samples.dart';
import 'support/update_fakes.dart';

/// Telas em 360 dp com fonte a 130%. Um overflow lança exceção no teste.
void main() {
  group('claro', () => _screens(VetPlusTheme.light));
  group('escuro', () => _screens(VetPlusTheme.dark));
}

void _screens(ThemeData theme) {
  Future<void> pumpNarrow(
    WidgetTester tester,
    Widget home, {
    double keyboard = 0,
  }) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      MaterialApp(theme: theme, home: home),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('card com brinco longo e cada status', (tester) async {
    for (final status in ['Disponivel', 'Inseminada', 'Fim da Vida']) {
      await pumpNarrow(
        tester,
        Scaffold(body: AnimalSummaryCard(animal: _animal(status))),
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('cabeçalho da lista e teclado aberto', (tester) async {
    final harness = AuthTestHarness();
    await harness.loadInitial();
    await pumpNarrow(
      tester,
      AnimalListScreen(
        provider: harness.dependencies.createAnimalProvider(),
        dependencies: harness.dependencies,
      ),
      keyboard: 280,
    );

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('fab-new-animal')), findsNothing);
  });

  testWidgets('várias fazendas: lista, filtros, cadastro e detalhe', (
    tester,
  ) async {
    const long = Farm(
      id: 'longa',
      name: 'Fazenda Nossa Senhora Aparecida do Vale Encantado',
      ownerProfileId: 'p1',
      createdBy: bia,
    );
    final repositories = _Animals();
    final provider = AnimalProvider(
      animals: repositories,
      breeds: FakeBreeds(),
      events: FakeEventRepository(),
      farms: const [boaVista, long],
      owner: ana,
    );
    final harness = AuthTestHarness();
    await pumpNarrow(
      tester,
      AnimalListScreen(provider: provider, dependencies: harness.dependencies),
    );
    expect(find.byKey(const Key('farm-group-fazenda1')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('list-filters-toggle')));
    await tester.pumpAndSettle();
    await tester.tapKey('filter-farm-longa');
    await tester.tapKey('filter-person-bia');
    expect(tester.takeException(), isNull);
    expect(
      tester.getBottomLeft(find.byKey(const Key('filter-apply'))).dy,
      lessThanOrEqualTo(640),
    );
    await tester.tapKey('filter-apply');
    expect(
      find.byKey(const Key('active-filter-farm-longa')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    await pumpNarrow(
      tester,
      CreateAnimalScreen(
        provider: provider,
        statusProvider: AnimalStatusProvider(_Statuses()),
      ),
    );
    await tester.tapKey('animal-farm');
    expect(tester.takeException(), isNull);

    await pumpNarrow(
      tester,
      AnimalDetailScreen(
        animal: repositories.animals.last,
        provider: provider,
        dependencies: harness.dependencies,
      ),
    );
    expect(find.byKey(const Key('detail-farm')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('remover fazenda: as duas confirmações com teclado', (
    tester,
  ) async {
    final harness = HerdTestHarness();
    await pumpNarrow(
      tester,
      ProfileScreen(dependencies: harness.dependencies),
    );
    await tester.scrollUntilVisible(
      find.byKey(const Key('farm-remove-fazenda1')),
      100,
    );
    await tester.tapKey('farm-remove-fazenda1');
    expect(tester.takeException(), isNull);
    await tester.tapKey('farm-remove-continue');
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await tester.pumpAndSettle();
    await tester.typeIn('farm-delete-word', 'Deletar');
    expect(tester.takeException(), isNull);
    await tester.tapKey('farm-delete-confirm');
    expect(harness.repository.removed, ['fazenda1']);
  });

  testWidgets('login com teclado deixa alcançar o botão ENTRAR', (
    tester,
  ) async {
    final harness = AuthTestHarness();
    await harness.loadInitial();
    await pumpNarrow(
      tester,
      LoginScreen(dependencies: harness.dependencies),
      keyboard: 400,
    );

    expect(tester.takeException(), isNull);
    final submit = find.byKey(const Key('login-submit'));
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(submit).dy, lessThanOrEqualTo(240));
  });

  testWidgets('exportar, importar e conferir conflitos', (tester) async {
    final a = FakeDevice('ra', ana)
      ..create('Mimosa do Vale Encantado', DateTime(2026, 12, 1));
    final b = FakeDevice('rb', bia)
      ..animals = Map.of(a.animals)
      ..known = a.known;
    for (final device in [a, b]) {
      device.edit(
        'Mimosa do Vale Encantado',
        AnimalField.description,
        'Descrição longa escrita por ${device.person.name}',
        DateTime(2026, 12, 2),
      );
    }
    final harness = HerdTestHarness()
      ..repository.snapshot = a.snapshot
      ..codec.herd = b.snapshot;

    await pumpNarrow(tester, HerdExportScreen(services: harness.services, farm: boaVista));
    await tester.tapKey('export-scope-partial');
    await tester.tapKey('export-period-custom');
    expect(tester.takeException(), isNull);

    await pumpNarrow(
      tester,
      HerdImportScreen(
        dependencies: harness.dependencies,
        services: harness.services,
        receivedPath: 'r.vtp',
      ),
    );
    await tester.typeIn('import-password', FakeHerdCodec.password);
    await tester.tapKey('import-open');
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.byType(ListTile), 50);
    await tester.ensureVisible(find.byType(ListTile));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ListTile));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('conflict-description-file')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('oferta, autorização, download e erro da atualização', (
    tester,
  ) async {
    final harness = HerdTestHarness();
    await harness.auth.loadInitial();
    final update = UpdateTestHarness()..installer.allowed = false;
    update.source.published = publishedVersion(
      '1.12.10',
      notes: List.filled(4, 'Uma explicação comprida do que mudou no app.'),
    );
    final dependencies = update.addTo(harness.dependencies);
    await update.controller.check();
    await pumpNarrow(
      tester,
      AnimalListScreen(
        provider: dependencies.createAnimalProvider(),
        dependencies: dependencies,
      ),
    );
    expect(find.byKey(const Key('update-export-hint')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('update-accept')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('update-permission')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('update-permission-open')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('update-progress')), findsOneWidget);
    expect(tester.takeException(), isNull);

    update.downloader.fail(UpdateError.corrupt);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('update-error')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await pumpNarrow(tester, ProfileScreen(dependencies: dependencies));
    expect(tester.takeException(), isNull);
  });

  testWidgets('estado vazio rola em área baixa', (tester) async {
    await pumpNarrow(
      tester,
      const Scaffold(
        body: SizedBox(
          height: 120,
          child: AsyncStatePanel(
            state: AsyncStatePanelState.empty,
            emptyTitle: 'Nenhum animal encontrado.',
            message: 'Ajuste a busca ou os filtros.',
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}

class _Animals extends FakeAnimalRepository {
  final animals = [
    _animal('Disponivel', farmId: 'fazenda1'),
    _animal('Fim da Vida', farmId: 'longa', by: bia),
  ];

  @override
  Future<List<Animal>> listAnimals() async => animals;
}

class _Statuses implements AnimalStatusRepository {
  @override
  Future<List<String>> listAnimalStatuses() async => ['Disponivel'];
}

Animal _animal(String status, {String farmId = 'f1', Author by = ana}) => Animal(
  id: 'a-$status',
  farmId: farmId,
  authorships: [Authorship(by)],
  earTag: 'BR636472638463',
  breed: _breed,
  name: 'Mimosa do Vale',
  description: '',
  birthDate: DateTime(2018, 7, 18),
  status: status,
);

final _breed = Breed(
  id: 'breed-1',
  name: 'Holandesa',
  type: 'Leite',
  predominantColors: const <String>[],
  temperament: 'Dócil',
  morphology: const <String, Object?>{},
  production: const <String, Object?>{},
  reproduction: const <String, Object?>{},
  adaptation: const <String, Object?>{},
  health: const <String, Object?>{},
  efficiency: const <String, Object?>{},
);
