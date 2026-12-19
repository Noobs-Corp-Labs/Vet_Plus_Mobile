import 'package:cloud_firestore/cloud_firestore.dart';

import '../repositories/firestore_local_document_verifier.dart';
import 'local_store_exception.dart';

/// Estado da sessão persistida no dispositivo.
///
/// Espelha o documento único `session/device` (data-model.md, coleção `session`).
class SessionState {
  const SessionState({required this.profileId, required this.active});

  /// Id do perfil autenticado (`profile_id`).
  final String profileId;

  /// `true` = sessão ativa; `false` = bloqueada.
  final bool active;
}

/// Contrato de persistência da sessão em `session/device` (research D5).
///
/// Permite substituir a implementação do Firestore local por uma
/// implementação em memória nos testes.
abstract interface class SessionStorage {
  /// Lê o documento da sessão. Retorna `null` quando o documento não existe.
  Future<SessionState?> read();

  /// Inicia a sessão para [profileId].
  Future<void> setActive(String profileId);

  /// Encerra a sessão, mantendo o `profile_id` quando já conhecido.
  Future<void> setInactive();
}

/// Implementação do [SessionStorage] sobre o Firestore local.
///
/// Grava no documento único `session/device` e lê sempre do cache local
/// (`Source.cache`), seguindo o padrão de [FirestoreVetPlusRepository].
class FirestoreSessionStorage implements SessionStorage {
  FirestoreSessionStorage(this._firestore);

  static const _cache = GetOptions(source: Source.cache);
  static const _deviceDocument = 'device';
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _sessions =>
      _firestore.collection('session');

  @override
  Future<SessionState?> read() async {
    // Consulta em vez de `doc().get()`: com `Source.cache`, ler um documento
    // que ainda não existe lança `unavailable`; a consulta volta vazia.
    final QuerySnapshot<Map<String, dynamic>> snapshot;
    try {
      snapshot = await _sessions
          .where(FieldPath.documentId, isEqualTo: _deviceDocument)
          .limit(1)
          .get(_cache);
    } on FirebaseException catch (error) {
      throw LocalStoreException(
        'Não foi possível ler a sessão local: ${error.message ?? error.code}',
      );
    }
    if (snapshot.docs.isEmpty) {
      return null;
    }
    final data = snapshot.docs.first.data();
    final profileId = data['profile_id'];
    final active = data['active'];
    if (profileId is! String || profileId.isEmpty || active is! bool) {
      throw const LocalStoreException('Sessão local inválida.');
    }
    return SessionState(profileId: profileId, active: active);
  }

  @override
  Future<void> setActive(String profileId) async {
    await _writeSession({
      'profile_id': profileId,
      'active': true,
      'updated_at': Timestamp.now(),
    });
  }

  @override
  Future<void> setInactive() async {
    await _writeSession({
      'profile_id': (await read())?.profileId,
      'active': false,
      'updated_at': Timestamp.now(),
    });
  }

  Future<void> _writeSession(Map<String, Object?> data) {
    final reference = _sessions.doc(_deviceDocument);
    return confirmLocalWrite(
      write: reference.set(data),
      reference: reference,
      description: 'session',
      isApplied: (saved) =>
          saved['profile_id'] == data['profile_id'] &&
          saved['active'] == data['active'],
    );
  }
}
