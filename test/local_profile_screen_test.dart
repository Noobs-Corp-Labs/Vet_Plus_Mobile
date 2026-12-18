import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/models/breed.dart';
import 'package:vet_plus/models/event.dart';
import 'package:vet_plus/models/user.dart';
import 'package:vet_plus/repositories/local_profile_repository.dart';
import 'package:vet_plus/repositories/vet_plus_repository.dart';
import 'package:vet_plus/screens/home_screen.dart';
import 'package:vet_plus/services/app_dependencies.dart';
import 'package:vet_plus/services/local_store_exception.dart';

class _FakeRepositories
    implements
        UserRepository,
        AnimalRepository,
        BreedRepository,
        EventRepository,
        LocalProfileRepository {
  _FakeRepositories({this.profiles = const [], this.failure});

  final List<UserResponse> profiles;
  final Object? failure;

  @override
  Future<List<UserResponse>> listLocalProfiles() async {
    if (failure case final error?) {
      throw error;
    }
    return profiles;
  }

  @override
  Future<UserResponse> register(UserRegistration registration) async =>
      throw StateError('Registration is outside this test.');

  @override
  Future<List<Animal>> listAnimals() async => [];

  @override
  Future<Animal> getAnimal(String identifier) async =>
      throw StateError('Animal access is outside this test.');

  @override
  Future<Animal> createAnimal(AnimalCreate animal) async =>
      throw StateError('Animal access is outside this test.');

  @override
  Future<List<Breed>> listBreeds() async => [];

  @override
  Future<Breed> getBreed(String identifier) async =>
      throw StateError('Breed access is outside this test.');

  @override
  Future<List<Event>> listForAnimal(String animalId) async => [];

  @override
  Future<Event> createEvent(EventCreate event) async =>
      throw StateError('Event access is outside this test.');
}

AppDependencies _dependencies(_FakeRepositories repositories) =>
    AppDependencies(
      users: repositories,
      animals: repositories,
      breeds: repositories,
      events: repositories,
      localProfiles: repositories,
    );

UserResponse _profile() => const UserResponse(
  id: 'profile-1',
  name: 'Ana Silva',
  email: 'ana@example.com',
  isActive: true,
  isAdmin: false,
);

void _setTallViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _openProfiles(
  WidgetTester tester,
  _FakeRepositories repositories,
) async {
  _setTallViewport(tester);
  await tester.pumpWidget(
    MaterialApp(home: HomeScreen(dependencies: _dependencies(repositories))),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('PERFIL LOCAL'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Home opens the saved device-only profile without a session', (
    WidgetTester tester,
  ) async {
    await _openProfiles(tester, _FakeRepositories(profiles: [_profile()]));

    expect(find.text('Ana Silva'), findsOneWidget);
    expect(find.text('ana@example.com'), findsOneWidget);
    expect(
      find.text('Perfil local; nenhuma sessão foi iniciada.'),
      findsOneWidget,
    );
    expect(find.textContaining('somente neste dispositivo'), findsOneWidget);
  });

  testWidgets('local profile screen distinguishes empty and failure states', (
    WidgetTester tester,
  ) async {
    await _openProfiles(tester, _FakeRepositories());
    expect(find.text('Nenhum perfil local encontrado.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await _openProfiles(
      tester,
      _FakeRepositories(failure: const LocalStoreException('Falha de leitura')),
    );
    expect(find.text('Falha de leitura'), findsOneWidget);
  });
}
