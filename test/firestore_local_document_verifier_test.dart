import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/repositories/firestore_local_document_verifier.dart';

void main() {
  test('waits for a local document snapshot to become available', () async {
    final snapshots = StreamController<bool>();
    addTearDown(snapshots.close);

    final verified = verifyLocalDocumentExists(snapshots.stream, 'breed');
    snapshots.add(false);
    snapshots.add(true);

    await expectLater(verified, completes);
  });
}
