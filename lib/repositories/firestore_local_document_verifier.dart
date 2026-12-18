import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../services/local_store_exception.dart';

Future<void> verifyLocalDocumentExists(
  Stream<bool> existenceSnapshots,
  String description,
) async {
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
    await verified.future.timeout(const Duration(seconds: 5));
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
