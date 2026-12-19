import 'dart:async';

import 'package:flutter/foundation.dart';

import 'herd_file_gateway.dart';

/// Arquivo tocado em outro app, guardado até uma tela poder abri-lo.
///
/// Só as telas de quem já entrou, ou está sem fazenda, o retiram com [take].
/// Assim ele sobrevive ao login e ao cadastro (FR-026 da spec 009).
class IncomingHerdFile extends ChangeNotifier {
  IncomingHerdFile(this._gateway);

  final HerdFileGateway _gateway;
  String? _path;

  bool get isWaiting => _path != null;

  Future<void> start() async {
    _gateway.incoming.listen(_receive);
    final initial = await _gateway.takeInitial();
    if (initial != null) {
      _receive(initial);
    }
  }

  String? take() {
    final path = _path;
    _path = null;
    return path;
  }

  void _receive(String path) {
    final previous = _path;
    if (previous != null) {
      unawaited(_gateway.discard(previous));
    }
    _path = path;
    notifyListeners();
  }
}
