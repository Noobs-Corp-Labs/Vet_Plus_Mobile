import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/models/event.dart';
import 'package:vet_plus/repositories/vet_plus_repository.dart';
import 'package:vet_plus/services/api_client.dart';
import 'package:vet_plus/services/local_store_exception.dart';

class EventProvider extends ChangeNotifier {
  EventProvider(this._repository);

  final EventRepository _repository;

  List<Event> _events = [];
  List<Event> get events => List.unmodifiable(_events);

  bool isLoading = false;
  bool isCreating = false;
  String? error;
  String? createError;

  Future<void> loadForAnimal(String animalId) async {
    isLoading = true;
    error = null;
    notifyListeners();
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
}
