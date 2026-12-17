import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/main.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/models/breed.dart';
import 'package:vet_plus/models/event.dart';
import 'package:vet_plus/models/user.dart';
import 'package:vet_plus/repositories/vet_plus_repository.dart';
import 'package:vet_plus/screens/registration_screen.dart';
import 'package:vet_plus/services/app_dependencies.dart';

class _TestAssetBundle extends CachingAssetBundle {
  static final Uint8List _pixelPng = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAAC0lEQVR4nGNgAAIAAAUAAXpeqz8AAAAASUVORK5CYII=',
  );

  @override
  Future<ByteData> load(String key) {
    if (key == 'assets/vetplustexticon.png') {
      return Future.value(ByteData.sublistView(_pixelPng));
    }
    return rootBundle.load(key);
  }
}

class _UnusedUserRepository implements UserRepository {
  @override
  Future<UserResponse> register(UserRegistration registration) async =>
      throw StateError('Registration is not submitted by this test.');
}

class _UnusedAnimalRepository implements AnimalRepository {
  @override
  Future<List<Animal>> listAnimals() async =>
      throw StateError('Animal access is not part of this test.');

  @override
  Future<Animal> getAnimal(String identifier) async =>
      throw StateError('Animal access is not part of this test.');

  @override
  Future<Animal> createAnimal(AnimalCreate animal) async =>
      throw StateError('Animal access is not part of this test.');
}

class _UnusedBreedRepository implements BreedRepository {
  @override
  Future<List<Breed>> listBreeds() async =>
      throw StateError('Breed access is not part of this test.');

  @override
  Future<Breed> getBreed(String identifier) async =>
      throw StateError('Breed access is not part of this test.');
}

class _UnusedEventRepository implements EventRepository {
  @override
  Future<List<Event>> listForAnimal(String animalId) async =>
      throw StateError('Event access is not part of this test.');

  @override
  Future<Event> createEvent(EventCreate event) async =>
      throw StateError('Event access is not part of this test.');
}

AppDependencies _fakeDependencies() => AppDependencies(
  users: _UnusedUserRepository(),
  animals: _UnusedAnimalRepository(),
  breeds: _UnusedBreedRepository(),
  events: _UnusedEventRepository(),
);

void main() {
  testWidgets('registration action opens the API-backed registration form', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      DefaultAssetBundle(
        bundle: _TestAssetBundle(),
        child: MyApp(dependencies: _fakeDependencies()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('REGISTRE-SE'));
    await tester.pumpAndSettle();

    expect(find.byType(RegistrationScreen), findsOneWidget);
    expect(find.byKey(const Key('registration-name')), findsOneWidget);
  });
}
