import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/breed.dart';
import '../models/herd.dart';
import '../models/merge_plan.dart';
import '../repositories/vet_plus_repository.dart';
import '../services/herd_file_codec.dart';
import '../services/herd_merge.dart';
import '../services/herd_services.dart';
import '../services/local_store_exception.dart';
import '../utils/plain_text.dart';

/// Estado da importação: arquivo, senha, resumo e gravação (spec 009).
class HerdImportProvider extends ChangeNotifier {
  HerdImportProvider(this._services, this._breeds);

  final HerdServices _services;
  final BreedRepository _breeds;

  String? _path;
  Uint8List? _bytes;
  MergePlan? _plan;
  Map<String, String> _breedNames = const {};
  final ConflictChoices _choices = {};
  bool _busy = false;
  bool _saving = false;
  String? _error;
  bool _disposed = false;

  bool get hasFile => _bytes != null;

  /// Preenchido depois de abrir o arquivo com a senha certa.
  MergePlan? get plan => _plan;
  bool get busy => _busy;

  /// `true` a partir da confirmação, exceto se a gravação falhar.
  bool get saving => _saving;
  String? get error => _error;

  String breedName(String id) => _breedNames[id] ?? id;

  bool takesFile(String animalId, FieldDiff diff) =>
      _choices[(animalId, diff.field)] ?? diff.takesFileByDefault;

  void choose(String animalId, AnimalField field, {required bool takeFile}) {
    _choices[(animalId, field)] = takeFile;
    notifyListeners();
  }

  /// `false` quando a pessoa desiste da escolha e o arquivo continua o mesmo.
  Future<bool> pick() async {
    var chosen = false;
    await _run(() async {
      final path = await _services.files.pick();
      if (path != null) {
        chosen = true;
        await _load(path);
      }
    });
    return chosen;
  }

  /// Arquivo que veio de outro app.
  Future<void> receive(String path) => _run(() => _load(path));

  Future<void> open(String password) => _run(() async {
    final file = await _services.codec.decode(_bytes!, password);
    final breeds = await _breeds.listBreeds();
    _breedNames = {
      for (final Breed(:id, :name) in breeds) id: name,
      for (final Breed(:id, :name) in file.breeds) id: name,
    };
    // Raça que nem o aparelho nem o arquivo conhecem deixaria a lista de
    // animais sem abrir (arquivo de versão mais nova, ou forjado).
    if (!file.animals.every(
      (animal) => _breedNames.containsKey(animal.values[AnimalField.breedId]),
    )) {
      throw const HerdFileException(HerdFileError.newerVersion);
    }
    // Duas raças de ids diferentes com o mesmo nome deixariam o seletor
    // ambíguo.
    final names = {for (final breed in breeds) plainText(breed.name): breed.id};
    for (final breed in file.breeds) {
      final owner = names[plainText(breed.name)];
      if (owner != null && owner != breed.id) {
        throw const HerdFileException(HerdFileError.damaged);
      }
    }
    _plan = mergeHerds(
      local: await _services.repository.readSnapshot(file.farm.id),
      file: file,
      deviceBreeds: breeds,
    );
  });

  /// Grava o resultado; `false` em caso de erro, com o motivo em [error].
  Future<bool> confirm() async {
    final plan = _plan;
    if (plan == null || _busy) {
      return false;
    }
    _saving = true;
    final done = await _run(
      () => _services.repository.applyImport(plan, _choices),
    );
    // Depois de gravar, a tela só espera ser fechada: confirmar de novo
    // trocaria o ponto de desfazer.
    _saving = done;
    notifyListeners();
    return done;
  }

  @override
  void notifyListeners() {
    if (!_disposed) {
      super.notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _discard();
    super.dispose();
  }

  Future<void> _load(String path) async {
    _discard();
    _path = path;
    final bytes = await _services.files.read(path);
    HerdFileCodec.checkSignature(bytes);
    _bytes = bytes;
  }

  void _discard() {
    final path = _path;
    _path = null;
    _bytes = null;
    if (path != null) {
      unawaited(_services.files.discard(path));
    }
  }

  Future<bool> _run(Future<void> Function() action) async {
    if (_busy) {
      return false;
    }
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on HerdFileException catch (error) {
      _error = error.error.message;
    } on LocalStoreException catch (error) {
      _error = error.message;
    } on FileSystemException {
      _error = 'Não foi possível ler o arquivo. Tente escolhê-lo de novo.';
    } on PlatformException {
      _error = 'Não foi possível abrir a escolha de arquivos.';
    } finally {
      _busy = false;
      notifyListeners();
    }
    return false;
  }
}
