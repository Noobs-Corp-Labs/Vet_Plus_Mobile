import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../repositories/firestore_local_document_verifier.dart';
import 'theme_preferences.dart';

/// Guarda a escolha em `app_state/appearance`, só no aparelho e fora do `.vtp`.
class FirestoreThemePreferences implements ThemePreferences {
  FirestoreThemePreferences(this._firestore);

  static const _document = 'appearance';
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _states =>
      _firestore.collection('app_state');

  @override
  Future<ThemeMode> read() async {
    // Consulta em vez de `get()`: em cache, ler um documento inexistente lança
    // `unavailable`.
    final snapshot = await _states
        .where(FieldPath.documentId, isEqualTo: _document)
        .limit(1)
        .get(const GetOptions(source: Source.cache));
    if (snapshot.docs.isEmpty) return ThemeMode.system;
    return modeFromDocument(snapshot.docs.first.data());
  }

  /// [ThemeMode.system] se o documento não seguir o `data-model.md` da spec 011.
  static ThemeMode modeFromDocument(Map<String, Object?> data) =>
      ThemeMode.values.asNameMap()[data['theme_mode']] ?? ThemeMode.system;

  @override
  Future<void> save(ThemeMode mode) {
    final reference = _states.doc(_document);
    return confirmLocalWrite(
      write: reference.set({'theme_mode': mode.name}),
      reference: reference,
      description: 'theme mode',
      isApplied: (saved) => saved['theme_mode'] == mode.name,
    );
  }
}
