import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:vet_plus/models/breed.dart';
import 'package:vet_plus/models/farm.dart';
import 'package:vet_plus/models/herd.dart';
import 'package:vet_plus/models/merge_plan.dart';
import 'package:vet_plus/repositories/herd_repository.dart';
import 'package:vet_plus/repositories/vet_plus_repository.dart';
import 'package:vet_plus/services/app_dependencies.dart';
import 'package:vet_plus/services/herd_file_codec.dart';
import 'package:vet_plus/services/herd_file_gateway.dart';
import 'package:vet_plus/services/herd_services.dart';
import 'package:vet_plus/services/local_store_exception.dart';

import 'auth_test_doubles.dart';

/// Começo de um arquivo `.vtp` válido; o conteúdo vem do [FakeHerdCodec].
final vtpBytes = Uint8List.fromList([...'VETPLUS'.codeUnits, 0, 1, 0]);

/// A mesma fazenda de `herd_samples.dart`, como aparece nas telas.
const boaVista = Farm(
  id: 'fazenda1',
  name: 'Fazenda Boa Vista',
  ownerProfileId: 'p1',
  createdBy: Author(id: 'p1', name: 'Ana'),
);

class FakeHerdRepository implements HerdRepository {
  HerdSnapshot? snapshot;
  List<FarmOverview> overviews = const [
    FarmOverview(farm: boaVista, animalCount: 12),
  ];
  UndoableImport? undoable;
  DateTime? exportedAt;
  final removed = <String>[];
  MergePlan? imported;
  ConflictChoices? choices;
  int undoCount = 0;
  Object? failure;
  bool failsToList = false;

  /// Executado no lugar da gravação, por exemplo para criar a fazenda.
  void Function()? onChange;

  @override
  Future<HerdSnapshot?> readSnapshot(String farmId) async =>
      snapshot?.farm.id == farmId ? snapshot : null;

  @override
  Future<List<FarmOverview>> listOverviews() async =>
      failsToList ? throw const LocalStoreException('Sem leitura.') : overviews;

  @override
  Future<UndoableImport?> readUndoable() async => undoable;

  @override
  Future<void> markExported(String farmId, DateTime at) async {
    exportedAt = at;
    overviews = [
      for (final overview in overviews)
        overview.farm.id == farmId
            ? FarmOverview(
                farm: overview.farm,
                animalCount: overview.animalCount,
                lastExportAt: at,
              )
            : overview,
    ];
  }

  @override
  Future<void> removeFarm(String farmId) async {
    if (failure case final failure?) {
      throw failure;
    }
    removed.add(farmId);
    onChange?.call();
  }

  @override
  Future<void> applyImport(MergePlan plan, ConflictChoices choices) async {
    if (failure case final failure?) {
      throw failure;
    }
    imported = plan;
    this.choices = Map.of(choices);
    onChange?.call();
  }

  @override
  Future<void> undoLastImport() async {
    if (failure case final failure?) {
      throw failure;
    }
    undoCount++;
    onChange?.call();
  }
}

class FakeHerdFiles implements HerdFileGateway {
  bool delivers = true;
  String? pickedPath = 'rebanho.vtp';
  Uint8List? content = vtpBytes;
  String? initial;
  final savedNames = <String>[];
  final sharedNames = <String>[];
  final discarded = <String>[];
  final incomingController = StreamController<String>.broadcast();

  @override
  Future<bool> save(Uint8List bytes, String name) async {
    savedNames.add(name);
    return delivers;
  }

  @override
  Future<bool> share(Uint8List bytes, String name) async {
    sharedNames.add(name);
    return delivers;
  }

  @override
  Future<String?> pick() async => pickedPath;

  @override
  Future<Uint8List> read(String path) async =>
      content ?? (throw FileSystemException('ausente', path));

  @override
  Future<void> discard(String path) async => discarded.add(path);

  @override
  Future<String?> takeInitial() async => initial;

  @override
  Stream<String> get incoming => incomingController.stream;
}

/// Sem criptografia: guarda o que foi exportado e devolve [herd] com a senha
/// certa.
class FakeHerdCodec implements HerdFileCodec {
  static const password = 'senha-certa';

  HerdSnapshot? herd;
  HerdSnapshot? encoded;

  @override
  int get iterations => 1;

  @override
  Future<Uint8List> encode(
    HerdSnapshot herd,
    String password,
    DateTime exportedAt,
  ) async {
    encoded = herd;
    return vtpBytes;
  }

  @override
  Future<HerdSnapshot> decode(Uint8List bytes, String password) async =>
      password == FakeHerdCodec.password
      ? herd!
      : throw const HerdFileException(HerdFileError.wrongPassword);
}

class FakeBreeds implements BreedRepository {
  @override
  Future<List<Breed>> listBreeds() async => [_breed('holandesa', 'Holandesa')];

  @override
  Future<Breed> getBreed(String identifier) async =>
      _breed(identifier, identifier);

  static Breed _breed(String id, String name) => Breed(
    id: id,
    name: name,
    type: 'Leite',
    predominantColors: const [],
    temperament: 'Dócil',
    morphology: const {},
    production: const {},
    reproduction: const {},
    adaptation: const {},
    health: const {},
    efficiency: const {},
  );
}

/// Dependências com os serviços do rebanho em memória.
class HerdTestHarness {
  HerdTestHarness() {
    final base = auth.dependencies;
    dependencies = AppDependencies(
      users: base.users,
      animals: base.animals,
      breeds: FakeBreeds(),
      events: base.events,
      farms: base.farms,
      localProfiles: base.localProfiles,
      auth: base.auth,
      appearance: base.appearance,
      herd: services,
    );
  }

  final auth = AuthTestHarness();
  final repository = FakeHerdRepository();
  final files = FakeHerdFiles();
  final codec = FakeHerdCodec();
  late final services = HerdServices(
    repository: repository,
    files: files,
    codec: codec,
  );
  late final AppDependencies dependencies;
}
