import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/models/breed.dart';
import 'package:vet_plus/models/event.dart';
import 'package:vet_plus/models/user.dart';
import 'package:vet_plus/providers/animal_provider.dart';
import 'package:vet_plus/providers/animal_status_provider.dart';
import 'package:vet_plus/repositories/vet_plus_repository.dart';
import 'package:vet_plus/screens/animal_detail_screen.dart';
import 'package:vet_plus/screens/animal_list_screen.dart';
import 'package:vet_plus/screens/create_animal_screen.dart';
import 'package:vet_plus/services/api_client.dart';
import 'package:vet_plus/services/app_dependencies.dart';

const _breedId = '507f1f77bcf86cd799439011';

Breed _breed() => Breed(
  id: _breedId,
  name: 'Holandesa',
  type: 'Taurina',
  predominantColors: const ['Preto e branco'],
  temperament: 'Calmo',
  morphology: const {},
  production: const {},
  reproduction: const {},
  adaptation: const {},
  health: const {},
  efficiency: const {},
);

Animal _animal(String id) => Animal(
  id: id,
  earTag: 'BR123',
  breed: _breed(),
  name: 'Mimosa',
  description: 'Animal leiteiro',
  birthDate: DateTime(2023, 2, 3),
  status: 'Disponivel',
);

class _FakeRepositories
    implements
        UserRepository,
        AnimalRepository,
        BreedRepository,
        AnimalStatusRepository,
        EventRepository {
  List<Animal> animals = [_animal('animal-1')];
  List<Breed> breeds = [_breed()];
  List<String> statuses = const [
    'Disponivel',
    'Lactante',
    'Gravida',
    'Inseminada',
    'Fim da Vida',
  ];
  Object? listFailure;
  Object? createFailure;
  String? requestedEventAnimalId;
  AnimalCreate? submittedAnimal;

  @override
  Future<UserResponse> register(UserRegistration registration) async =>
      throw StateError('User registration is outside this test.');

  @override
  Future<List<Animal>> listAnimals() async {
    final error = listFailure;
    if (error != null) {
      throw error;
    }
    return animals;
  }

  @override
  Future<Animal> getAnimal(String identifier) async =>
      animals.firstWhere((animal) => animal.id == identifier);

  @override
  Future<Animal> createAnimal(AnimalCreate animal) async {
    final error = createFailure;
    if (error != null) {
      throw error;
    }
    submittedAnimal = animal;
    final created = Animal(
      id: 'animal-created',
      earTag: animal.earTag,
      breed: breeds.singleWhere((breed) => breed.id == animal.breedId),
      name: animal.name,
      description: animal.description,
      birthDate: animal.birthDate,
      status: animal.status ?? 'Disponivel',
    );
    animals = [...animals, created];
    return created;
  }

  @override
  Future<List<Breed>> listBreeds() async => breeds;

  @override
  Future<Breed> getBreed(String identifier) async =>
      breeds.singleWhere((breed) => breed.id == identifier);

  @override
  Future<List<String>> listAnimalStatuses() async => statuses;

  @override
  Future<List<Event>> listForAnimal(String animalId) async {
    requestedEventAnimalId = animalId;
    return [];
  }

  @override
  Future<Event> createEvent(EventCreate event) async =>
      throw StateError('Event creation is outside this test.');
}

AnimalProvider _provider(_FakeRepositories repositories) =>
    AnimalProvider(animals: repositories, breeds: repositories);

AppDependencies _dependencies(_FakeRepositories repositories) =>
    AppDependencies(
      users: repositories,
      animals: repositories,
      breeds: repositories,
      events: repositories,
      animalStatuses: repositories,
    );

void main() {
  testWidgets('animal list renders API-backed fields', (
    WidgetTester tester,
  ) async {
    final repositories = _FakeRepositories();
    await tester.pumpWidget(
      MaterialApp(
        home: AnimalListScreen(
          provider: _provider(repositories),
          dependencies: _dependencies(repositories),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mimosa'), findsOneWidget);
    expect(find.text('Animal leiteiro'), findsOneWidget);
    expect(find.text('Status: Disponivel'), findsOneWidget);
    expect(find.text('Brinco: BR123'), findsOneWidget);
  });

  testWidgets('animal list distinguishes empty and error states', (
    WidgetTester tester,
  ) async {
    final emptyRepositories = _FakeRepositories()..animals = [];
    await tester.pumpWidget(
      MaterialApp(
        home: AnimalListScreen(
          provider: _provider(emptyRepositories),
          dependencies: _dependencies(emptyRepositories),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Nenhum animal encontrado.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    final errorRepositories = _FakeRepositories()
      ..listFailure = const ApiClientException(
        statusCode: 503,
        message: 'Backend unavailable',
      );
    await tester.pumpWidget(
      MaterialApp(
        home: AnimalListScreen(
          provider: _provider(errorRepositories),
          dependencies: _dependencies(errorRepositories),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Backend unavailable'), findsOneWidget);
  });

  testWidgets('animal detail shows its current response fields', (
    WidgetTester tester,
  ) async {
    final repositories = _FakeRepositories();
    await tester.pumpWidget(
      MaterialApp(
        home: AnimalDetailScreen(
          animal: _animal('animal-1'),
          dependencies: _dependencies(repositories),
        ),
      ),
    );

    expect(find.text('Mimosa'), findsNWidgets(2));
    expect(find.text('BR123'), findsOneWidget);
    expect(find.text('Animal leiteiro'), findsOneWidget);
    expect(find.text('Holandesa'), findsOneWidget);
    expect(find.text('Disponivel'), findsOneWidget);

    await tester.tap(find.text('EVENTOS'));
    await tester.pumpAndSettle();
    expect(find.text('Eventos de Mimosa'), findsOneWidget);
    expect(repositories.requestedEventAnimalId, 'animal-1');
  });

  testWidgets('create form validates required data before submission', (
    WidgetTester tester,
  ) async {
    final repositories = _FakeRepositories();
    await tester.pumpWidget(
      MaterialApp(
        home: CreateAnimalScreen(
          provider: _provider(repositories),
          statusProvider: AnimalStatusProvider(repositories),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('CADASTRAR ANIMAL'));
    await tester.tap(find.text('CADASTRAR ANIMAL'));
    await tester.pump();

    expect(find.text('Informe o nome do animal.'), findsOneWidget);
    expect(find.text('Selecione uma raça.'), findsOneWidget);
    expect(find.text('Informe a data de nascimento.'), findsOneWidget);
    expect(repositories.submittedAnimal, isNull);
  });

  testWidgets(
    'create form submits the selected breed ID and refreshes the list',
    (WidgetTester tester) async {
      final repositories = _FakeRepositories()..animals = [];
      final provider = _provider(repositories);
      await tester.pumpWidget(
        MaterialApp(
          home: CreateAnimalScreen(
            provider: provider,
            statusProvider: AnimalStatusProvider(repositories),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('animal-name')), 'Mimosa');
      await tester.enterText(
        find.byKey(const Key('animal-description')),
        'Animal leiteiro',
      );
      await tester.enterText(find.byKey(const Key('animal-ear-tag')), 'br123');
      await tester.enterText(
        find.byKey(const Key('animal-birth-date')),
        '2023-02-03',
      );
      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Holandesa').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byType(DropdownButtonFormField<String>).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<String>).last);
      await tester.pumpAndSettle();
      for (final status in repositories.statuses) {
        expect(find.text(status), findsWidgets);
      }
      await tester.tap(find.text('Lactante'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('CADASTRAR ANIMAL'));
      await tester.tap(find.text('CADASTRAR ANIMAL'));
      await tester.pumpAndSettle();

      expect(repositories.submittedAnimal?.breedId, _breedId);
      expect(repositories.submittedAnimal?.earTag, 'BR123');
      expect(repositories.submittedAnimal?.status, 'Lactante');
      expect(provider.animals.single.name, 'Mimosa');
      expect(find.text('Animal cadastrado com sucesso.'), findsOneWidget);
    },
  );
}
