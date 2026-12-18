import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/providers/animal_status_provider.dart';
import 'package:vet_plus/repositories/vet_plus_repository.dart';
import 'package:vet_plus/services/local_store_exception.dart';

class _FakeStatusRepository implements AnimalStatusRepository {
  _FakeStatusRepository({this.statuses = const [], this.failure});

  final List<String> statuses;
  final Object? failure;

  @override
  Future<List<String>> listAnimalStatuses() async {
    if (failure case final error?) throw error;
    return statuses;
  }
}

void main() {
  test('loads labels in repository order and clears loading', () async {
    final provider = AnimalStatusProvider(
      _FakeStatusRepository(statuses: ['Lactante', 'Disponivel']),
    );

    await provider.loadStatuses();

    expect(provider.statuses, ['Lactante', 'Disponivel']);
    expect(provider.error, isNull);
    expect(provider.isLoading, isFalse);
  });

  test('distinguishes an empty catalog from a local read failure', () async {
    final emptyProvider = AnimalStatusProvider(_FakeStatusRepository());
    await emptyProvider.loadStatuses();
    expect(emptyProvider.statuses, isEmpty);
    expect(emptyProvider.error, isNull);

    final failedProvider = AnimalStatusProvider(
      _FakeStatusRepository(
        failure: const LocalStoreException('Status cache unavailable'),
      ),
    );
    await failedProvider.loadStatuses();
    expect(failedProvider.error, 'Status cache unavailable');
    expect(failedProvider.isLoading, isFalse);
  });
}
