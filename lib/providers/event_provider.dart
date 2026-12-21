import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/models/event.dart';
import 'package:vet_plus/models/herd.dart';
import 'package:vet_plus/repositories/vet_plus_repository.dart';
import 'package:vet_plus/services/api_client.dart';
import 'package:vet_plus/services/local_store_exception.dart';
import 'package:vet_plus/utils/plain_text.dart';

class EventProvider extends ChangeNotifier {
  EventProvider(this._repository);

  final EventRepository _repository;

  List<Event> _events = [];
  List<Event> get events => List.unmodifiable(_events);

  String? _typeFilter;
  DateTime? _dayFilter;
  String? _personFilter;

  /// Raw event type value; `null` means the "Todos" chip.
  String? get typeFilter => _typeFilter;
  set typeFilter(String? value) {
    if (_typeFilter == value) {
      return;
    }
    _typeFilter = value;
    notifyListeners();
  }

  /// Day picked on the calendar; `null` means every day.
  DateTime? get dayFilter => _dayFilter;
  set dayFilter(DateTime? value) {
    if (_dayFilter == value) {
      return;
    }
    _dayFilter = value;
    notifyListeners();
  }

  /// Id de quem registrou; `null` mostra todas as pessoas.
  String? get personFilter => _personFilter;
  set personFilter(String? value) {
    if (_personFilter == value) {
      return;
    }
    _personFilter = value;
    notifyListeners();
  }

  /// Quem registrou os eventos carregados, em ordem alfabética.
  List<Author> get people => [
    for (final person in Authorship.newestByPerson([
      for (final event in _events)
        if (event.author case final author?)
          Authorship(author, event.eventDate),
    ]).values)
      person.author,
  ]..sort((a, b) => plainText(a.name).compareTo(plainText(b.name)));

  /// Derivation over [_events]: type filter (raw value, `null` = all) →
  /// day filter (same date, time ignored) → `eventDate` DESC.
  List<Event> get visibleEvents {
    final type = _typeFilter;
    final day = _dayFilter;
    final person = _personFilter;
    final visible = _events.where((event) {
      if (type != null && event.type != type) {
        return false;
      }
      if (person != null && event.author?.id != person) {
        return false;
      }
      if (day != null && !_isSameDay(event.eventDate, day)) {
        return false;
      }
      return true;
    }).toList();
    visible.sort((a, b) => b.eventDate.compareTo(a.eventDate));
    return List.unmodifiable(visible);
  }

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool isLoading = false;
  bool isCreating = false;
  String? error;
  String? createError;

  Future<void> loadForAnimal(String animalId) async {
    isLoading = true;
    error = null;
    await _notifyAfterBuild();
    try {
      _events = await _repository.listForAnimal(animalId);
    } on LocalStoreException catch (exception) {
      _events = [];
      error = exception.message;
    } on ApiClientException catch (exception) {
      _events = [];
      error = exception.message;
    } on SocketException {
      _events = [];
      error = 'Serviço indisponível. Verifique sua conexão.';
    } on HttpException catch (exception) {
      _events = [];
      error = exception.message;
    } on FormatException catch (exception) {
      _events = [];
      error = exception.message;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<Event?> createEvent(EventCreate event) async {
    if (isCreating) {
      return null;
    }
    isCreating = true;
    createError = null;
    notifyListeners();
    try {
      final created = await _repository.createEvent(event);
      // Success must show everything, so the previously selected filters are
      // cleared. Fields are assigned directly to avoid a double notification;
      // the final notifyListeners in `finally` already covers this change.
      _typeFilter = null;
      _dayFilter = null;
      _personFilter = null;
      await loadForAnimal(event.animalId);
      return created;
    } on LocalStoreException catch (exception) {
      createError = exception.message;
    } on ApiClientException catch (exception) {
      createError = exception.message;
    } on SocketException {
      createError = 'Serviço indisponível. Verifique sua conexão.';
    } on HttpException catch (exception) {
      createError = exception.message;
    } on FormatException catch (exception) {
      createError = exception.message;
    } finally {
      isCreating = false;
      notifyListeners();
    }
    return null;
  }

  /// Notifies listeners without ever doing so *during* a build.
  ///
  /// `loadForAnimal()` is commonly kicked off from `initState`. A plain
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
