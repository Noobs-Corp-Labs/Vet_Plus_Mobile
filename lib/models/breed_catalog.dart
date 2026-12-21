import 'dart:convert';

import '../utils/plain_text.dart';
import 'breed.dart';

/// Padrão dos ids da lista oficial (`assets/data/breeds.json`).
final RegExp catalogBreedId = RegExp(r'^[a-z0-9]+(-[a-z0-9]+)*$');

/// Padrão geral de ids dentro de um arquivo `.vtp`.
final RegExp fileBreedId = RegExp(r'^[A-Za-z0-9_-]{1,128}$');

const _breedKeys = {
  '_id',
  'name',
  'type',
  'version',
  'predominant_colors',
  'temperament',
  'morphology',
  'production',
  'reproduction',
  'adaptation',
  'health',
  'efficiency',
};

const _blocks = [
  'morphology',
  'production',
  'reproduction',
  'adaptation',
  'health',
  'efficiency',
];

/// Lê uma raça de uma lista ou de um arquivo, recusando qualquer campo
/// inválido ou chave desconhecida (contracts/breeds-json.md).
Breed parseBreedStrict(Object? record, {required RegExp idPattern}) {
  if (record is! Map<String, dynamic>) {
    throw const FormatException('Each breed must be a JSON object.');
  }
  if (record.keys.any((key) => !_breedKeys.contains(key))) {
    throw const FormatException('Breed has an unknown key.');
  }
  final id = record['_id'];
  if (id is! String || !idPattern.hasMatch(id)) {
    throw const FormatException('Breed ID is invalid.');
  }
  for (final field in ['name', 'type', 'temperament']) {
    final value = record[field];
    if (value is! String || value.trim().isEmpty) {
      throw FormatException('Breed $field is required.');
    }
  }
  final version = record['version'];
  if (version is! int || version < 1) {
    throw const FormatException('Breed version must be an integer ≥ 1.');
  }
  final colors = record['predominant_colors'];
  if (colors is! List || colors.any((color) => color is! String)) {
    throw const FormatException('Breed predominant_colors must be strings.');
  }
  if (_blocks.any((field) => record[field] is! Map)) {
    throw const FormatException('Breed characteristics must be objects.');
  }
  return Breed.fromJson(record);
}

/// Confere ids e nomes únicos (nome sem acento nem maiúsculas).
void checkUniqueBreeds(Iterable<Breed> breeds) {
  final ids = <String>{};
  final names = <String>{};
  for (final breed in breeds) {
    if (!ids.add(breed.id)) {
      throw const FormatException('Breed IDs must be unique.');
    }
    if (!names.add(plainText(breed.name))) {
      throw const FormatException('Breed names must be unique.');
    }
  }
}

/// Lista de raças com número de versão: a base do APK e a publicada no site.
class BreedCatalog {
  BreedCatalog({
    required this.version,
    required this.updatedAt,
    required List<Breed> breeds,
  }) : breeds = List.unmodifiable(breeds);

  final int version;
  final String updatedAt;
  final List<Breed> breeds;

  /// Lê [source] por inteiro; qualquer violação lança [FormatException].
  factory BreedCatalog.parse(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Breed catalog must be a JSON object.');
    }
    if (decoded['schema'] != 1) {
      throw const FormatException('Unsupported breed catalog schema.');
    }
    final version = decoded['version'];
    if (version is! int || version < 1) {
      throw const FormatException('Catalog version must be an integer ≥ 1.');
    }
    final updatedAt = decoded['updated_at'];
    if (updatedAt is! String ||
        !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(updatedAt) ||
        !_isRealDate(updatedAt)) {
      throw const FormatException('Catalog updated_at must be AAAA-MM-DD.');
    }
    final records = decoded['breeds'];
    if (records is! List || records.isEmpty) {
      throw const FormatException('Catalog breeds must be a non-empty array.');
    }
    final breeds = [
      for (final record in records)
        parseBreedStrict(record, idPattern: catalogBreedId),
    ];
    checkUniqueBreeds(breeds);
    return BreedCatalog(version: version, updatedAt: updatedAt, breeds: breeds);
  }
}

/// Resultado de aplicar uma lista de raças ao que o aparelho já tem.
class BreedMergeResult {
  const BreedMergeResult({
    this.added = const [],
    this.updated = const [],
    this.retired = const [],
    this.writes = const [],
  });

  /// Raças que o aparelho não tinha.
  final List<Breed> added;

  /// Raças que o aparelho tinha com versão menor.
  final List<Breed> updated;

  /// Raças `list` que a lista deixou de trazer (agora `offered: false`).
  final List<Breed> retired;

  /// Tudo o que precisa ser gravado (inclui `added`, `updated` e `retired`).
  final List<Breed> writes;
}

/// A regra única de "qual raça vale", igual para o APK, a lista baixada e o
/// arquivo `.vtp` (data-model.md, "Regra de aplicação").
class BreedMerge {
  const BreedMerge._();

  static BreedMergeResult apply(
    Iterable<Breed> stored,
    Iterable<Breed> incoming, {
    required BreedSource source,
    required bool retireMissing,
  }) {
    final current = {for (final breed in stored) breed.id: breed};
    final added = <Breed>[];
    final updated = <Breed>[];
    final retired = <Breed>[];
    final writes = <Breed>[];
    final seen = <String>{};
    for (final breed in incoming) {
      seen.add(breed.id);
      final existing = current[breed.id];
      if (existing == null) {
        final write = breed.copyWith(offered: true, source: source);
        added.add(write);
        writes.add(write);
      } else if (breed.version > existing.version) {
        // Uma raça da lista continua da lista se um arquivo só a atualiza.
        final write = breed.copyWith(
          offered: true,
          source: existing.source == BreedSource.list
              ? BreedSource.list
              : source,
        );
        updated.add(write);
        writes.add(write);
      } else if (source == BreedSource.list &&
          existing.source == BreedSource.file) {
        // Já está igual ou mais nova; só passa a pertencer à lista.
        writes.add(existing.copyWith(source: BreedSource.list));
      }
    }
    if (retireMissing) {
      for (final existing in current.values) {
        if (existing.source == BreedSource.list &&
            existing.offered &&
            !seen.contains(existing.id)) {
          final write = existing.copyWith(offered: false);
          retired.add(write);
          writes.add(write);
        }
      }
    }
    return BreedMergeResult(
      added: added,
      updated: updated,
      retired: retired,
      writes: writes,
    );
  }
}

bool _isRealDate(String text) {
  final year = int.parse(text.substring(0, 4));
  final month = int.parse(text.substring(5, 7));
  final day = int.parse(text.substring(8, 10));
  final date = DateTime.utc(year, month, day);
  return date.year == year && date.month == month && date.day == day;
}
