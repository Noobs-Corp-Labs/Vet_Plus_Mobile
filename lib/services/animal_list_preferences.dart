import 'package:cloud_firestore/cloud_firestore.dart';

import '../repositories/firestore_local_document_verifier.dart';

/// Guarda no aparelho as fazendas que a pessoa tirou da lista de animais.
///
/// Guardar as ocultas, e não as escolhidas, faz uma fazenda nova aparecer sem
/// outra gravação (research D9 da spec 012).
abstract interface class AnimalListPreferences {
  Future<Set<String>> readHiddenFarms();

  Future<void> saveHiddenFarms(Set<String> ids);
}

/// Em `app_state/animal_list`, fora do `.vtp`.
class FirestoreAnimalListPreferences implements AnimalListPreferences {
  FirestoreAnimalListPreferences(this._firestore);

  static const _document = 'animal_list';
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _states =>
      _firestore.collection('app_state');

  @override
  Future<Set<String>> readHiddenFarms() async {
    // Consulta em vez de `get()`: em cache, ler um documento inexistente lança
    // `unavailable`.
    final snapshot = await _states
        .where(FieldPath.documentId, isEqualTo: _document)
        .limit(1)
        .get(const GetOptions(source: Source.cache));
    return switch (snapshot.docs.firstOrNull?.data()['hidden_farm_ids']) {
      final List<Object?> ids => ids.whereType<String>().toSet(),
      _ => {},
    };
  }

  @override
  Future<void> saveHiddenFarms(Set<String> ids) {
    final reference = _states.doc(_document);
    return confirmLocalWrite(
      write: reference.set({'hidden_farm_ids': ids.toList()}),
      reference: reference,
      description: 'hidden farms',
      isApplied: (saved) =>
          (saved['hidden_farm_ids'] as List).toSet().containsAll(ids),
    );
  }
}
