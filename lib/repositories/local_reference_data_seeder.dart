import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/animal_status.dart';
import '../models/breed.dart';
import '../services/local_store_exception.dart';
import 'firestore_record_codec.dart';

class LocalReferenceDataSeeder {
  LocalReferenceDataSeeder(this._firestore);

  static const _breedAsset = 'assets/data/breeds.json';
  static const _statusAsset = 'assets/data/animal_statuses.json';
  static const _revision = 1;
  static const _statusIds = [
    'Disponivel',
    'Lactante',
    'Gravida',
    'Inseminada',
    'Fim da Vida',
  ];

  final FirebaseFirestore _firestore;

  static List<Breed> decodeBreeds(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! List || decoded.isEmpty) {
      throw const FormatException('Breed catalog must be a non-empty array.');
    }
    final ids = <String>{};
    return decoded
        .map((record) {
          if (record is! Map<String, dynamic>) {
            throw const FormatException('Each breed must be a JSON object.');
          }
          final id = record['_id'];
          if (id is! String || id.trim().isEmpty || !ids.add(id)) {
            throw const FormatException(
              'Breed IDs must be non-empty and unique.',
            );
          }
          if (['name', 'type', 'temperament'].any(
            (field) =>
                record[field] is! String || (record[field] as String).isEmpty,
          )) {
            throw const FormatException('Breed text fields are required.');
          }
          final colors = record['predominant_colors'];
          if (colors is! List || colors.any((color) => color is! String)) {
            throw const FormatException(
              'Breed predominant_colors must be strings.',
            );
          }
          if ([
            'morphology',
            'production',
            'reproduction',
            'adaptation',
            'health',
            'efficiency',
          ].any((field) => record[field] is! Map)) {
            throw const FormatException(
              'Breed characteristics must be objects.',
            );
          }
          return Breed.fromJson(record);
        })
        .toList(growable: false);
  }

  static List<AnimalStatus> decodeAnimalStatuses(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! List || decoded.length != _statusIds.length) {
      throw const FormatException('Exactly five animal statuses are required.');
    }
    final statuses = <AnimalStatus>[];
    for (var index = 0; index < decoded.length; index++) {
      final value = decoded[index];
      if (value is! Map<String, dynamic> ||
          value['_id'] != _statusIds[index] ||
          value['label'] != value['_id'] ||
          value['is_active'] != true ||
          value['sort_order'] != index) {
        throw const FormatException(
          'Animal status values or order are invalid.',
        );
      }
      statuses.add(AnimalStatus.fromJson(value));
    }
    return List.unmodifiable(statuses);
  }

  Future<void> seedIfMissing() async {
    final metadata = await _firestore
        .collection('_metadata')
        .where(FieldPath.documentId, isEqualTo: 'reference_data')
        .limit(1)
        .get(const GetOptions(source: Source.cache));
    final marker = _firestore.collection('_metadata').doc('reference_data');
    final revisions = Map<String, dynamic>.from(
      metadata.docs.isEmpty ? <String, dynamic>{} : metadata.docs.first.data(),
    );
    final breeds = decodeBreeds(await rootBundle.loadString(_breedAsset));
    final statuses = decodeAnimalStatuses(
      await rootBundle.loadString(_statusAsset),
    );

    await _seedRecords(
      marker: marker,
      revisions: revisions,
      revisionField: 'breed_revision',
      collection: _firestore.collection('breeds'),
      records: breeds,
      id: (breed) => breed.id,
      data: FirestoreRecordCodec.breedData,
      description: 'breed',
    );
    await _seedRecords(
      marker: marker,
      revisions: revisions,
      revisionField: 'animal_status_revision',
      collection: _firestore.collection('animal_statuses'),
      records: statuses,
      id: (status) => status.id,
      data: (status) => {
        'label': status.label,
        'is_active': status.isActive,
        'sort_order': status.sortOrder,
      },
      description: 'animal status',
    );
    await _verify(marker, 'reference-data metadata');
  }

  Future<void> _seedRecords<T>({
    required DocumentReference<Map<String, dynamic>> marker,
    required Map<String, dynamic> revisions,
    required String revisionField,
    required CollectionReference<Map<String, dynamic>> collection,
    required List<T> records,
    required String Function(T) id,
    required Map<String, Object?> Function(T) data,
    required String description,
  }) async {
    if (revisions[revisionField] != _revision) {
      for (final record in records) {
        _observeWrite(
          collection.doc(id(record)).set(data(record)),
          '$description ${id(record)}',
        );
      }
      revisions[revisionField] = _revision;
      _observeWrite(
        marker.set(revisions, SetOptions(merge: true)),
        '$description revision',
      );
    }
    for (final record in records) {
      await _verify(collection.doc(id(record)), '$description ${id(record)}');
    }
  }

  Future<void> _verify(
    DocumentReference<Map<String, dynamic>> reference,
    String description,
  ) async {
    if (!(await reference.get(const GetOptions(source: Source.cache))).exists) {
      throw LocalStoreException('Could not verify local $description.');
    }
  }

  void _observeWrite(Future<void> write, String description) {
    unawaited(
      write.then<void>(
        (_) {},
        onError: (Object error, StackTrace stackTrace) => debugPrint(
          'Firestore write acknowledgement failed for $description: $error',
        ),
      ),
    );
  }
}
