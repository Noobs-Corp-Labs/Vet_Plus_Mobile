import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/models/animal_filters.dart';
import 'package:vet_plus/models/breed.dart';
import 'package:vet_plus/models/farm.dart';
import 'package:vet_plus/models/herd.dart';
import 'package:vet_plus/repositories/vet_plus_repository.dart';
import 'package:vet_plus/services/animal_list_preferences.dart';
import 'package:vet_plus/services/api_client.dart';
import 'package:vet_plus/services/local_store_exception.dart';
import 'package:vet_plus/utils/farm_names.dart';
import 'package:vet_plus/utils/plain_text.dart';

class AnimalProvider extends ChangeNotifier {
  AnimalProvider({
    required AnimalRepository animals,
    required BreedRepository breeds,
    required EventRepository events,
    required this.farms,
    this.owner,
    this._preferences,
  }) : _animalsRepository = animals,
       _breedsRepository = breeds,
       _eventsRepository = events;

  final AnimalRepository _animalsRepository;
  final BreedRepository _breedsRepository;
  final EventRepository _eventsRepository;
  final AnimalListPreferences? _preferences;

  /// Fazendas do aparelho, em ordem alfabética.
  final List<Farm> farms;

  /// Nomes para separar e escolher as fazendas, por id.
  late final Map<String, String> farmLabels = farmNames(farms);

  /// Pessoa deste aparelho.
  final Author? owner;

  /// Em ordem alfabética.
  List<Animal> _animals = [];
  List<Breed> _breeds = [];

  List<Animal> get animals => List.unmodifiable(_animals);
  List<Breed> get breeds => List.unmodifiable(_breeds);

  String _query = '';
  AnimalFilters _filters = const AnimalFilters();
  bool _filtersRead = false;

  String get query => _query;
  set query(String value) {
    if (_query == value) {
      return;
    }
    _query = value;
    notifyListeners();
  }

  AnimalFilters get filters => _filters;

  /// Escolher todas as fazendas é o mesmo que não escolher nenhuma.
  set filters(AnimalFilters value) {
    final normalized = value.farmIds.containsAll(farms.map((farm) => farm.id))
        ? value.copyWith(farmIds: const {})
        : value;
    if (_filters == normalized) {
      return;
    }
    final farmsChanged = !setEquals(normalized.farmIds, _filters.farmIds);
    _filters = normalized;
    if (farmsChanged) {
      unawaited(_saveFarms());
    }
    notifyListeners();
  }

  List<Farm> get shownFarms => _farmsIn(_filters);

  List<Farm> _farmsIn(AnimalFilters filters) => filters.farmIds.isEmpty
      ? farms
      : [
          for (final farm in farms)
            if (filters.farmIds.contains(farm.id)) farm,
        ];

  List<Animal> get visibleAnimals => List.unmodifiable(_matching(_filters));

  /// Quantos animais a lista mostraria com [filters] e a busca atual.
  int countWith(AnimalFilters filters) => _matching(filters).length;

  Iterable<Animal> _matching(AnimalFilters filters) {
    final query = plainText(_query);
    return _animals.where(
      (animal) =>
          (filters.farmIds.isEmpty ||
              filters.farmIds.contains(animal.farmId)) &&
          (filters.statuses.isEmpty ||
              filters.statuses.contains(animal.status)) &&
          (filters.personIds.isEmpty ||
              (_peopleByAnimal[animal.id] ?? const {}).any(
                filters.personIds.contains,
              )) &&
          (query.isEmpty ||
              plainText(animal.name).contains(query) ||
              plainText(animal.earTag ?? '').contains(query)),
    );
  }

  /// Uma fazenda sem animais só aparece quando nada além da escolha de fazendas
  /// está filtrando.
  List<AnimalGroup> get groups {
    final byFarm = <String, List<Animal>>{};
    for (final animal in _matching(_filters)) {
      byFarm.putIfAbsent(animal.farmId, () => []).add(animal);
    }
    final onlyFarms =
        plainText(_query).isEmpty &&
        _filters.statuses.isEmpty &&
        _filters.personIds.isEmpty;
    return [
      for (final farm in shownFarms)
        if (byFarm[farm.id] case final animals?)
          AnimalGroup(farm, animals)
        else if (onlyFarms)
          AnimalGroup(farm, const []),
    ];
  }

  Future<void> _readFarms() async {
    final preferences = _preferences;
    if (_filtersRead || preferences == null) {
      return;
    }
    _filtersRead = true;
    final ids = {for (final farm in farms) farm.id};
    final Set<String> hidden;
    try {
      hidden = await preferences.readHiddenFarms();
    } catch (_) {
      // Sem a escolha anterior, a lista mostra todas as fazendas.
      return;
    }
    final shown = ids.difference(hidden);
    if (shown.length < ids.length && shown.isNotEmpty) {
      _filters = _filters.copyWith(farmIds: shown);
    }
    // Uma fazenda que saiu do aparelho e voltar depois deve aparecer.
    if (shown.isEmpty ? hidden.isNotEmpty : !ids.containsAll(hidden)) {
      await _saveFarms();
    }
  }

  Future<void> _saveFarms() async {
    final shown = _filters.farmIds;
    try {
      await _preferences?.saveHiddenFarms({
        if (shown.isNotEmpty)
          for (final farm in farms)
            if (!shown.contains(farm.id)) farm.id,
      });
    } catch (error) {
      // A escolha continua valendo nesta abertura do app.
      debugPrint('Escolha de fazendas não gravada: $error');
    }
  }

  Map<String, Set<String>> _peopleByAnimal = const {};
  List<Author> _people = const [];
  bool _peopleRead = false;
  bool isLoadingPeople = false;
  String? peopleError;

  /// Quem tem registros nas fazendas do aparelho, em ordem alfabética.
  /// Preenchido por [loadPeople].
  List<Author> get people => _people;

  /// Reúne as pessoas, se algo mudou desde a última vez. Lê todos os eventos:
  /// por isso só acontece quando o filtro é usado (research D7 da spec 012).
  Future<void> loadPeople() async {
    if (_peopleRead || isLoadingPeople) {
      return;
    }
    isLoadingPeople = true;
    peopleError = null;
    await _notifyAfterBuild();
    try {
      final byEvent = await _eventsRepository.authorshipsByAnimal();
      final all = <Authorship>[];
      final byAnimal = <String, Set<String>>{};
      for (final animal in _animals) {
        final newest = Authorship.newestByPerson([
          ...animal.authorships,
          ...?byEvent[animal.id],
        ]);
        all.addAll(newest.values);
        byAnimal[animal.id] = newest.keys.toSet();
      }
      _peopleByAnimal = byAnimal;
      _people = [
        for (final person in Authorship.newestByPerson(all).values)
          person.author,
      ]..sort((a, b) => plainText(a.name).compareTo(plainText(b.name)));
      _peopleRead = true;
    } on LocalStoreException catch (error) {
      peopleError = error.message;
    } finally {
      isLoadingPeople = false;
      notifyListeners();
    }
  }

  /// Avisa que animais ou eventos mudaram.
  Future<void> refreshPeople() async {
    _peopleRead = false;
    if (_filters.personIds.isNotEmpty) {
      await loadPeople();
    }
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
      await _readFarms();
      final animals = await _animalsRepository.listAnimals();
      final names = {
        for (final animal in animals) animal.id: plainText(animal.name),
      };
      _animals = [...animals]
        ..sort((a, b) => names[a.id]!.compareTo(names[b.id]!));
      await refreshPeople();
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

  /// [farmId] pode faltar quando o aparelho só tem uma fazenda.
  Future<Animal?> createAnimal(AnimalCreate animal, {String? farmId}) =>
      _save(() async {
        final created = await _animalsRepository.createAnimal(
          animal,
          farmId: farmId ?? farms.single.id,
        );
        // FR-009: after a successful create the list must show everything,
        // so the previously selected filters are cleared. Fields are assigned
        // directly to avoid a double notification; the final notifyListeners
        // in `_save` already covers this change.
        _query = '';
        final shown = _filters.farmIds;
        _filters = AnimalFilters(
          farmIds: shown.isEmpty || shown.contains(created.farmId)
              ? shown
              : shown.length + 1 == farms.length
              ? const {}
              : {...shown, created.farmId},
        );
        if (!setEquals(shown, _filters.farmIds)) {
          unawaited(_saveFarms());
        }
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
}
