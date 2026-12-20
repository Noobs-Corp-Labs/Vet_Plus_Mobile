import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../services/local_store_exception.dart';

const _defaultTimeout = Duration(seconds: 5);

/// Confirma [write] pelo snapshot local, sem esperar o futuro da escrita.
///
/// Com a rede desabilitada, o futuro de `set`/`update` só completa quando o
/// servidor confirma, ou seja, nunca. [isApplied] recebe os dados locais e diz
/// se a escrita já aparece neles; em atualizações, checar só a existência do
/// documento aceitaria o valor antigo.
Future<void> confirmLocalWrite({
  required Future<void> write,
  required DocumentReference<Map<String, dynamic>> reference,
  required String description,
  bool Function(Map<String, dynamic> data)? isApplied,
  Duration timeout = _defaultTimeout,
}) async {
  _reportFailure(write, description);
  await verifyLocalDocumentExists(
    reference.snapshots().map((snapshot) {
      final data = snapshot.data();
      return data != null && (isApplied?.call(data) ?? true);
    }),
    description,
    timeout,
  );
}

/// Como [confirmLocalWrite], para um lote que apaga [reference].
Future<void> confirmLocalDelete({
  required Future<void> write,
  required DocumentReference<Map<String, dynamic>> reference,
  required String description,
  Duration timeout = _defaultTimeout,
}) async {
  _reportFailure(write, description);
  await verifyLocalDocumentExists(
    reference.snapshots().map((snapshot) => !snapshot.exists),
    description,
    timeout,
  );
}

void _reportFailure(Future<void> write, String description) {
  unawaited(
    write.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {
        debugPrint(
          'Firestore write acknowledgement failed for $description: $error',
        );
      },
    ),
  );
}

Future<void> verifyLocalDocumentExists(
  Stream<bool> existenceSnapshots,
  String description, [
  Duration timeout = _defaultTimeout,
]) async {
  final verified = Completer<void>();
  final subscription = existenceSnapshots.listen(
    (exists) {
      if (exists && !verified.isCompleted) {
        verified.complete();
      }
    },
    onError: (Object error, StackTrace stackTrace) {
      if (!verified.isCompleted) {
        verified.completeError(error, stackTrace);
      }
    },
  );

  try {
    await verified.future.timeout(timeout);
  } on TimeoutException {
    throw LocalStoreException('Timed out verifying local $description.');
  } on FirebaseException catch (error) {
    throw LocalStoreException(
      'Could not verify local $description: ${error.message ?? error.code}',
    );
  } finally {
    await subscription.cancel();
  }
}
