import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/animal.dart';
import '../models/herd.dart';

/// Estado desta cópia do app, gravado em `sync/device`.
class DeviceSync {
  const DeviceSync({
    required this.replica,
    required this.firstReplica,
    required this.known,
    this.lastExportAt,
    this.undoImportId,
    this.undoImportedAt,
  });

  /// O número 0 fica reservado para o que foi gravado antes da 1.1.0.
  DeviceSync.first(String replica)
    : this(
        replica: replica,
        firstReplica: replica,
        known: SeenNumbers({replica: 0}),
      );

  final String replica;

  /// Nunca muda; identifica os dados gravados antes da 1.1.0.
  final String firstReplica;
  final SeenNumbers known;
  final DateTime? lastExportAt;
  final String? undoImportId;
  final DateTime? undoImportedAt;

  /// Carimbos de [fields], cada um com o próprio número.
  Map<AnimalField, FieldStamp> stamp(
    Iterable<AnimalField> fields,
    Author by,
    DateTime now,
  ) {
    var next = known.maxOf(replica) + 1;
    return {
      for (final field in fields)
        field: FieldStamp(
          replica: replica,
          number: next++,
          at: now.millisecondsSinceEpoch,
          by: by,
        ),
    };
  }
}

/// Converte o rebanho entre o Firestore e os objetos comparáveis.
///
/// Campos em `data-model.md` da spec 009. Os novos são opcionais na leitura: os
/// documentos da 1.0.0 continuam válidos sem migração.
abstract final class HerdRecordCodec {
  static Map<String, Object?> knownData(SeenNumbers known) => {
    for (final replica in known.replicas)
      replica: {
        'max': known.maxOf(replica),
        'extra': known.extraOf(replica).toList(),
      },
  };

  static SeenNumbers knownFromData(Object? value) {
    final data = Map<String, dynamic>.from(value! as Map);
    return SeenNumbers(
      {
        for (final MapEntry(:key, :value) in data.entries)
          key: (value as Map)['max'] as int,
      },
      {
        for (final MapEntry(:key, :value) in data.entries)
          key: {...((value as Map)['extra'] as List).cast<int>()},
      },
    );
  }

  static DeviceSync deviceFromDocument(Map<String, dynamic> data) {
    final undo = data['undo'] as Map?;
    return DeviceSync(
      replica: data['r'] as String,
      firstReplica: data['first_r'] as String,
      known: knownFromData(data['known']),
      lastExportAt: (data['last_export_at'] as Timestamp?)?.toDate(),
      undoImportId: undo?['import_id'] as String?,
      undoImportedAt: (undo?['imported_at'] as Timestamp?)?.toDate(),
    );
  }

  /// Valores comparáveis do formulário, com o mesmo padrão de status da
  /// gravação.
  static Map<AnimalField, String?> valuesOf(AnimalCreate animal) => {
    AnimalField.name: animal.name,
    AnimalField.status: animal.status ?? 'Disponivel',
    AnimalField.earTag: animal.earTag,
    AnimalField.breedId: animal.breedId,
    AnimalField.birthDate: _dateOnly(animal.birthDate),
    AnimalField.description: animal.description,
  };

  /// [owner] responde pelos dados sem autoria (FR-029).
  static HerdAnimal animalFromDocument(
    String id,
    Map<String, dynamic> data, {
    required DeviceSync device,
    required Author owner,
  }) {
    final stamps = data['field_stamps'] as Map?;
    return HerdAnimal(
      id: id,
      values: {
        for (final field in AnimalField.values)
          field: field == AnimalField.birthDate
              ? _dateOnly((data[field.key] as Timestamp).toDate())
              : data[field.key] as String?,
      },
      stamps: {
        for (final field in AnimalField.values)
          field: switch (stamps?[field.key]) {
            final Map<Object?, Object?> stamp => _stampFromData(stamp),
            _ => FieldStamp(
              replica: device.firstReplica,
              number: 0,
              by: owner,
            ),
          },
      },
    );
  }

  static Map<String, Object?> animalData(HerdAnimal animal, String farmId) => {
    for (final field in AnimalField.values)
      if (animal.values[field] case final value?)
        field.key: field == AnimalField.birthDate
            ? Timestamp.fromDate(DateTime.parse(value))
            : value,
    'field_stamps': stampsData(animal.stamps),
    'farm_id': farmId,
  };

  static Map<String, Object?> stampsData(Map<AnimalField, FieldStamp> stamps) =>
      {
        for (final MapEntry(key: field, value: stamp) in stamps.entries)
          field.key: {
            'r': stamp.replica,
            'n': stamp.number,
            'at': stamp.at,
            'by_id': stamp.by.id,
            'by_name': stamp.by.name,
            if (stamp.resolvedAt != null) 'resolved_at': stamp.resolvedAt,
          },
      };

  static HerdEvent eventFromDocument(
    String id,
    Map<String, dynamic> data, {
    required Author owner,
  }) => HerdEvent(
    id: id,
    animalId: data['animal_id'] as String,
    type: data['type'] as String,
    description: data['description'] as String,
    eventDate: (data['event_date'] as Timestamp).toDate(),
    createdAt: switch (data['created_at']) {
      final String value => DateTime.tryParse(value),
      final Timestamp value => value.toDate(),
      _ => null,
    },
    author: switch (data['author_id']) {
      final String authorId => Author(
        id: authorId,
        name: data['author_name'] as String,
      ),
      _ => owner,
    },
    statusFrom: data['status_from'] as String?,
    statusTo: data['status_to'] as String?,
  );

  static Map<String, Object?> eventData(HerdEvent event, String farmId) => {
    'animal_id': event.animalId,
    'type': event.type,
    'description': event.description,
    'event_date': Timestamp.fromDate(event.eventDate),
    if (event.createdAt != null)
      'created_at': event.createdAt!.toIso8601String(),
    'author_id': event.author.id,
    'author_name': event.author.name,
    if (event.statusFrom != null) 'status_from': event.statusFrom,
    if (event.statusTo != null) 'status_to': event.statusTo,
    'farm_id': farmId,
  };

  static FieldStamp _stampFromData(Map<Object?, Object?> data) => FieldStamp(
    replica: data['r']! as String,
    number: data['n']! as int,
    at: data['at'] as int?,
    by: Author(
      id: data['by_id']! as String,
      name: data['by_name']! as String,
    ),
    resolvedAt: data['resolved_at'] as int?,
  );

  static String _dateOnly(DateTime value) =>
      value.toIso8601String().substring(0, 'aaaa-mm-dd'.length);
}
