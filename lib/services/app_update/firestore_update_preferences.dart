import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/app_version.dart';
import '../../repositories/firestore_local_document_verifier.dart';
import 'app_update.dart';

/// Guarda a recusa em `app_state/update`, só no aparelho e fora do `.vtp`.
class FirestoreUpdatePreferences implements UpdatePreferences {
  FirestoreUpdatePreferences(this._firestore);

  static const _document = 'update';
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _states =>
      _firestore.collection('app_state');

  @override
  Future<DeclinedUpdate?> readDeclined() async {
    // Consulta em vez de `get()`: em cache, ler um documento inexistente lança
    // `unavailable`.
    final snapshot = await _states
        .where(FieldPath.documentId, isEqualTo: _document)
        .limit(1)
        .get(const GetOptions(source: Source.cache));
    if (snapshot.docs.isEmpty) return null;
    return declinedFromDocument(snapshot.docs.first.data());
  }

  /// `null` se o documento não seguir o `data-model.md` da spec 010.
  static DeclinedUpdate? declinedFromDocument(Map<String, Object?> data) {
    if (data case {
      'declined_version': final String text,
      'declined_on': final String day,
    }) {
      final version = AppVersion.tryParse(text);
      if (version != null) return (version: version, day: day);
    }
    return null;
  }

  @override
  Future<void> decline(DeclinedUpdate declined) {
    final reference = _states.doc(_document);
    final data = {
      'declined_version': declined.version.toString(),
      'declined_on': declined.day,
    };
    return confirmLocalWrite(
      write: reference.set(data),
      reference: reference,
      description: 'declined update',
      isApplied: (saved) => declinedFromDocument(saved) == declined,
    );
  }
}
