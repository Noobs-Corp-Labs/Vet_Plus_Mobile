import '../models/herd.dart';
import '../models/merge_plan.dart';

/// Situação do rebanho neste aparelho, mostrada no perfil.
class HerdSyncStatus {
  const HerdSyncStatus({this.lastExportAt, this.undoableImportAt});

  /// Última exportação completa; `null` se nunca houve.
  final DateTime? lastExportAt;

  /// Quando foi a importação que ainda pode ser desfeita, se houver.
  final DateTime? undoableImportAt;
}

/// Rebanho inteiro, para exportar, juntar e desfazer (spec 009).
abstract interface class HerdRepository {
  /// `null` quando o aparelho ainda não tem fazenda.
  Future<HerdSnapshot?> readSnapshot();

  Future<HerdSyncStatus> readStatus();

  Future<void> markExported(DateTime at);

  /// Grava o plano inteiro ou nada.
  Future<void> applyImport(MergePlan plan, ConflictChoices choices);

  /// Volta o rebanho ao estado anterior à última importação, inteiro ou nada.
  Future<void> undoLastImport();
}
