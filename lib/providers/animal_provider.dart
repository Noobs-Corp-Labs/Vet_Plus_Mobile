import 'dart:async';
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

  String _query = '';
  String? _statusFilter;

  String get query => _query;
  set query(String value) {
    if (_query == value) {
      return;
    }
    _query = value;
    notifyListeners();
  }

  String? get statusFilter => _statusFilter;
  set statusFilter(String? value) {
    if (_statusFilter == value) {
      return;
    }
    _statusFilter = value;
    notifyListeners();
  }

  List<Animal> get visibleAnimals {
    final status = _statusFilter;
    final normalizedQuery = _normalize(_query);
    final visible = _animals.where((animal) {
      if (status != null && animal.status != status) {
        return false;
      }
      if (normalizedQuery.isEmpty) {
        return true;
      }
      return _normalize(animal.name).contains(normalizedQuery) ||
          _normalize(animal.earTag ?? '').contains(normalizedQuery);
    }).toList();
    visible.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    return List.unmodifiable(visible);
  }

  bool isLoadingAnimals = false;
  bool isLoadingBreeds = false;
  bool isSaving = false;
  String? animalError;
  String? breedError;
  String? saveError;

  Future<void> loadAnimals() async {
    isLoadingAnimals = true;
    animalError = null;
    await _notifyAfterBuild();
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
    await _notifyAfterBuild();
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

  Future<Animal?> createAnimal(AnimalCreate animal) => _save(() async {
    final created = await _animalsRepository.createAnimal(animal);
    // FR-009: after a successful create the list must show everything,
    // so the previously selected filters are cleared. Fields are assigned
    // directly to avoid a double notification; the final notifyListeners
    // in `_save` already covers this change.
    _query = '';
    _statusFilter = null;
    return created;
  });

  /// Salva a edição do animal [id]. Busca e filtro da lista são mantidos.
  Future<Animal?> updateAnimal(String id, AnimalCreate animal) =>
      _save(() => _animalsRepository.updateAnimal(id, animal));

  Future<Animal?> _save(Future<Animal> Function() write) async {
    if (isSaving) {
      return null;
    }
    isSaving = true;
    saveError = null;
    notifyListeners();
    try {
      final saved = await write();
      await loadAnimals();
      return saved;
    } on LocalStoreException catch (error) {
      saveError = error.message;
    } on ApiClientException catch (error) {
      saveError = error.message;
    } on SocketException {
      saveError = 'Serviço indisponível. Verifique sua conexão.';
    } on HttpException catch (error) {
      saveError = error.message;
    } on FormatException catch (error) {
      saveError = error.message;
    } finally {
      isSaving = false;
      notifyListeners();
    }
    return null;
  }

  /// Notifies listeners without ever doing so *during* a build.
  ///
  /// `loadAnimals()`/`loadBreeds()` are commonly kicked off from `initState`
  /// (`unawaited(provider.loadBreeds())` in `CreateAnimalScreen`). A plain
  /// `notifyListeners()` there runs synchronously while the widget tree is
  /// still building, so any ancestor `AnimatedBuilder`/`ListenableBuilder`
  /// observing the same provider calls `setState()` during build and throws
  /// "setState() or markNeedsBuild() called during build".
  ///
  /// Yielding with `await null` is NOT enough: `unawaited()` resolves the
  /// microtask before the build phase ends, so the notification would still
  /// land mid-build. The notification is therefore re-queued onto the frame
  /// pipeline via `addPostFrameCallback`, which runs after the build/layout/
  /// paint phase completes.
  ///
  /// The loading flags are still assigned synchronously by the callers, so
  /// anything reading them right after the call sees the pending state; only
  /// the rebuild is deferred by one frame.
  Future<void> _notifyAfterBuild() {
    // Pure-Dart unit tests have no `WidgetsFlutterBinding`, so the frame
    // pipeline is unavailable and `WidgetsBinding.instance` throws a
    // `FlutterError` ("Binding has not yet been initialized"). Deferring is
    // only meaningful when a widget tree is actually building; fall back to an
    // immediate notification otherwise.
    final WidgetsBinding binding;
    try {
      binding = WidgetsBinding.instance;
    } on FlutterError {
      notifyListeners();
      return Future<void>.value();
    }
    final completer = Completer<void>();
    binding.addPostFrameCallback((_) {
      notifyListeners();
      if (!completer.isCompleted) {
        completer.complete();
      }
    });
    binding.scheduleFrame();
    return completer.future;
  }

  static const Map<String, String> _diacritics = {
    'á': 'a', 'à': 'a', 'ã': 'a', 'â': 'a', 'ä': 'a',
    'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
    'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
    'ó': 'o', 'ò': 'o', 'õ': 'o', 'ô': 'o', 'ö': 'o',
    'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
    'ç': 'c', 'ñ': 'n',
  };

  String _normalize(String value) {
    final buffer = StringBuffer();
    for (final char in value.toLowerCase().split('')) {
      buffer.write(_diacritics[char] ?? char);
    }
    return buffer.toString().trim();
  }
}
