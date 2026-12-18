import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/main.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/models/breed.dart';
import 'package:vet_plus/models/event.dart';
import 'package:vet_plus/models/user.dart';
import 'package:vet_plus/repositories/vet_plus_repository.dart';
import 'package:vet_plus/screens/animal_list_screen.dart';
import 'package:vet_plus/services/app_dependencies.dart';

class _UnexpectedUserRepository implements UserRepository {
  @override
  Future<UserResponse> register(UserRegistration registration) async =>
      throw StateError('Registration is outside this test.');
}

class _UnexpectedAnimalRepository implements AnimalRepository {
  @override
  Future<List<Animal>> listAnimals() async => [];

  @override
  Future<Animal> getAnimal(String identifier) async =>
      throw StateError('Animal access is outside this test.');

  @override
  Future<Animal> createAnimal(AnimalCreate animal) async =>
      throw StateError('Animal access is outside this test.');
}

class _UnexpectedBreedRepository implements BreedRepository {
  @override
  Future<List<Breed>> listBreeds() async =>
      throw StateError('Breed access is outside this test.');

  @override
  Future<Breed> getBreed(String identifier) async =>
      throw StateError('Breed access is outside this test.');
}

class _UnexpectedEventRepository implements EventRepository {
  @override
  Future<List<Event>> listForAnimal(String animalId) async =>
      throw StateError('Event access is outside this test.');

  @override
  Future<Event> createEvent(EventCreate event) async =>
      throw StateError('Event access is outside this test.');
}

AppDependencies _fakeDependencies() => AppDependencies(
  users: _UnexpectedUserRepository(),
  animals: _UnexpectedAnimalRepository(),
  breeds: _UnexpectedBreedRepository(),
  events: _UnexpectedEventRepository(),
);

void _setTallViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('entry advertises demo access and continues without login', (
    WidgetTester tester,
  ) async {
    _setTallViewport(tester);
    await tester.pumpWidget(MyApp(dependencies: _fakeDependencies()));
    await tester.pumpAndSettle();

    expect(find.text('ENTRAR'), findsOneWidget);
    expect(find.text('REGISTRE-SE'), findsOneWidget);

    await tester.tap(find.text('ENTRAR'));
    await tester.pumpAndSettle();

    expect(find.text('Acesso demonstrativo'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('CONTINUAR'), findsOneWidget);

    await tester.tap(find.text('CONTINUAR'));
    await tester.pumpAndSettle();

    expect(find.byType(AnimalListScreen), findsOneWidget);
    expect(find.text('Acesso demonstrativo'), findsOneWidget);
    expect(find.text('Nenhum animal por aqui ainda'), findsOneWidget);
  });

  testWidgets('cancel returns from the demo login to the entry screen', (
    WidgetTester tester,
  ) async {
    _setTallViewport(tester);
    await tester.pumpWidget(MyApp(dependencies: _fakeDependencies()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ENTRAR'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('CANCELAR'));
    await tester.pumpAndSettle();

    expect(find.text('REGISTRE-SE'), findsOneWidget);
    expect(find.text('ENTRAR'), findsOneWidget);
  });
}
