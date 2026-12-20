import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/herd.dart';
import '../services/herd_export_scope.dart';
import '../services/herd_services.dart';
import '../services/local_store_exception.dart';

enum ExportPeriod { all, week, month, custom }

enum ExportDestination { device, otherApp }

/// Estado da tela de exportação (US1 da spec 009).
class HerdExportProvider extends ChangeNotifier {
  HerdExportProvider(
    this._services,
    this._farmId, [
    this._now = DateTime.now,
  ]);

  final HerdServices _services;
  final String _farmId;
  final DateTime Function() _now;

  HerdSnapshot? _herd;
  HerdSnapshot? _selection;
  bool _partial = false;
  ExportPeriod _period = ExportPeriod.all;
  DateTime? _customFrom;
  DateTime? _customTo;
  Set<String> _animalIds = const {};
  bool _busy = false;
  String? _error;

  List<HerdAnimal> get animals => _herd?.animals ?? const [];
  bool get isLoaded => _herd != null;
  bool get partial => _partial;
  ExportPeriod get period => _period;
  DateTime? get customFrom => _customFrom;
  DateTime? get customTo => _customTo;

  /// Vazio significa todos.
  Set<String> get animalIds => _animalIds;
  bool get busy => _busy;
  String? get error => _error;

  /// O que vai no arquivo; `null` enquanto o recorte estiver incompleto.
  HerdSnapshot? get selection => _selection;

  /// O que falta para o recorte poder ser exportado, se faltar algo.
  String? get scopeProblem {
    if (!_partial) {
      return null;
    }
    final from = _customFrom;
    final to = _customTo;
    if (_period == ExportPeriod.custom) {
      if (from == null || to == null) {
        return 'Escolha as duas datas do período.';
      }
      if (to.isBefore(from)) {
        return 'A data final não pode ser anterior à inicial.';
      }
    }
    if (_period == ExportPeriod.all && _animalIds.isEmpty) {
      return 'Escolha um período ou alguns animais.';
    }
    if (_selection?.animals.isEmpty ?? false) {
      return 'Não há mudanças nem eventos para exportar com este filtro.';
    }
    return null;
  }

  Future<void> load() async {
    _error = null;
    notifyListeners();
    try {
      _herd = await _services.repository.readSnapshot(_farmId);
      if (_herd == null) {
        _error = 'A fazenda não está mais neste aparelho.';
      }
    } on LocalStoreException catch (error) {
      _error = error.message;
    }
    _refresh();
  }

  void setPartial(bool value) {
    _partial = value;
    _refresh();
  }

  void setPeriod(ExportPeriod value) {
    _period = value;
    _refresh();
  }

  void setCustomFrom(DateTime? value) {
    _customFrom = value;
    _refresh();
  }

  void setCustomTo(DateTime? value) {
    _customTo = value;
    _refresh();
  }

  void setAnimals(Set<String> ids) {
    _animalIds = Set.unmodifiable(ids);
    _refresh();
  }

  /// `true` quando o arquivo chegou ao destino; `false` se a pessoa cancelou
  /// ou houve erro, que fica em [error].
  Future<bool> export(ExportDestination destination, String password) async {
    final herd = _selection;
    if (herd == null || scopeProblem != null || _busy) {
      return false;
    }
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      final now = _now();
      final bytes = await _services.codec.encode(herd, password, now);
      final day = now.toIso8601String().substring(0, 'aaaa-mm-dd'.length);
      // Sem citar a fazenda (FR-006).
      final name = 'vet-plus-${herd.isPartial ? 'parcial-' : ''}$day.vtp';
      final delivered = switch (destination) {
        ExportDestination.device => await _services.files.save(bytes, name),
        ExportDestination.otherApp => await _services.files.share(bytes, name),
      };
      if (delivered && !herd.isPartial) {
        await _services.repository.markExported(_farmId, now);
      }
      return delivered;
    } on PlatformException {
      _error = 'Não foi possível entregar o arquivo. Tente outro destino.';
      return false;
    } on LocalStoreException catch (error) {
      _error = error.message;
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  void _refresh() {
    final herd = _herd;
    final scope = _scope();
    _selection = herd == null
        ? null
        : !_partial
        ? herd
        : scope == null
        ? null
        : selectScope(herd, scope);
    notifyListeners();
  }

  /// `null` se o recorte ainda estiver incompleto.
  ExportScope? _scope() {
    final now = _now();
    final today = DateTime(now.year, now.month, now.day);
    final animalIds = _animalIds.isEmpty ? null : _animalIds;
    switch (_period) {
      case ExportPeriod.all:
        return animalIds == null ? null : ExportScope(animalIds: animalIds);
      case ExportPeriod.week:
        return ExportScope(
          from: DateTime(now.year, now.month, now.day - 6),
          to: today,
          animalIds: animalIds,
        );
      case ExportPeriod.month:
        return ExportScope(
          from: DateTime(now.year, now.month),
          to: today,
          animalIds: animalIds,
        );
      case ExportPeriod.custom:
        final from = _customFrom;
        final to = _customTo;
        return from == null || to == null || to.isBefore(from)
            ? null
            : ExportScope(from: from, to: to, animalIds: animalIds);
    }
  }
}
