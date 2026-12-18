import 'package:material_ui/material_ui.dart';
import 'package:vet_plus/repositories/vet_plus_repository.dart';
import 'package:vet_plus/services/local_store_exception.dart';

class AnimalStatusProvider extends ChangeNotifier {
  AnimalStatusProvider(this._repository);

  final AnimalStatusRepository _repository;

  List<String> _statuses = [];
  List<String> get statuses => List.unmodifiable(_statuses);

  bool isLoading = false;
  String? error;

  Future<void> loadStatuses() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      _statuses = await _repository.listAnimalStatuses();
    } on LocalStoreException catch (exception) {
      _statuses = [];
      error = exception.message;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
