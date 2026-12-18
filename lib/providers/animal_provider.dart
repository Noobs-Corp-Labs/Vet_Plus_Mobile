import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/models/breed.dart';
import 'package:vet_plus/repositories/vet_plus_repository.dart';
import 'package:vet_plus/services/api_client.dart';
import 'package:vet_plus/services/local_store_exception.dart';

class AnimalProvider extends ChangeNotifier {
  AnimalProvider({
    required AnimalRepository animals,
    required BreedRepository breeds,
  }) : _animalsRepository = animals,
       _breedsRepository = breeds;

  final AnimalRepository _animalsRepository;
  final BreedRepository _breedsRepository;

  List<Animal> _animals = [];
  List<Breed> _breeds = [];

  List<Animal> get animals => List.unmodifiable(_animals);
  List<Breed> get breeds => List.unmodifiable(_breeds);

  bool isLoadingAnimals = false;
  bool isLoadingBreeds = false;
  bool isCreating = false;
  String? animalError;
  String? breedError;
  String? createError;

  Future<void> loadAnimals() async {
    isLoadingAnimals = true;
    animalError = null;
    notifyListeners();
    try {
      _animals = await _animalsRepository.listAnimals();
    } on LocalStoreException catch (error) {
      _animals = [];
      animalError = error.message;
    } on ApiClientException catch (error) {
      _animals = [];
      animalError = error.message;
    } on SocketException {
      _animals = [];
      animalError = 'Serviço indisponível. Verifique sua conexão.';
    } on HttpException catch (error) {
      _animals = [];
      animalError = error.message;
    } on FormatException catch (error) {
      _animals = [];
      animalError = error.message;
    } finally {
      isLoadingAnimals = false;
      notifyListeners();
    }
  }

  Future<void> loadBreeds() async {
    isLoadingBreeds = true;
    breedError = null;
    notifyListeners();
    try {
      _breeds = await _breedsRepository.listBreeds();
    } on LocalStoreException catch (error) {
      _breeds = [];
      breedError = error.message;
    } on ApiClientException catch (error) {
      _breeds = [];
      breedError = error.message;
    } on SocketException {
      _breeds = [];
      breedError = 'Serviço indisponível. Verifique sua conexão.';
    } on HttpException catch (error) {
      _breeds = [];
      breedError = error.message;
    } on FormatException catch (error) {
      _breeds = [];
      breedError = error.message;
    } finally {
      isLoadingBreeds = false;
      notifyListeners();
    }
  }

  Future<Animal> getAnimal(String identifier) =>
      _animalsRepository.getAnimal(identifier);

  Future<Animal?> createAnimal(AnimalCreate animal) async {
    if (isCreating) {
      return null;
    }
    isCreating = true;
    createError = null;
    notifyListeners();
    try {
      final created = await _animalsRepository.createAnimal(animal);
      await loadAnimals();
      return created;
    } on LocalStoreException catch (error) {
      createError = error.message;
    } on ApiClientException catch (error) {
      createError = error.message;
    } on SocketException {
      createError = 'Serviço indisponível. Verifique sua conexão.';
    } on HttpException catch (error) {
      createError = error.message;
    } on FormatException catch (error) {
      createError = error.message;
    } finally {
      isCreating = false;
      notifyListeners();
    }
    return null;
  }
}
