import '../models/farm.dart';
import '../models/herd.dart';
import '../models/merge_plan.dart';

/// Situação de uma fazenda neste aparelho, mostrada no perfil.
class FarmOverview {
  const FarmOverview({
    required this.farm,
    required this.animalCount,
    this.lastExportAt,
  });

  final Farm farm;
  final int animalCount;

  /// Última exportação completa; `null` se nunca houve.
  final DateTime? lastExportAt;
}

/// Importação que ainda pode ser desfeita.
class UndoableImport {
  const UndoableImport({
    required this.farmId,
    required this.importedAt,
    this.addedFarm = false,
  });

  final String farmId;
  final DateTime importedAt;

  /// Se a fazenda entrou no aparelho por essa importação.
  final bool addedFarm;
}

/// Fazendas inteiras, para exportar, juntar, desfazer e remover (specs 009 e
/// 012).
abstract interface class HerdRepository {
  /// `null` quando a fazenda não está no aparelho.
  Future<HerdSnapshot?> readSnapshot(String farmId);

  /// Em ordem alfabética.
  Future<List<FarmOverview>> listOverviews();

  Future<UndoableImport?> readUndoable();

  Future<void> markExported(String farmId, DateTime at);

  /// Grava o plano inteiro ou nada.
  Future<void> applyImport(MergePlan plan, ConflictChoices choices);

  /// Volta ao estado anterior à última importação, inteiro ou nada.
  Future<void> undoLastImport();

  /// Apaga deste aparelho a fazenda e tudo o que é dela, inteiro ou nada.
  Future<void> removeFarm(String farmId);
}
