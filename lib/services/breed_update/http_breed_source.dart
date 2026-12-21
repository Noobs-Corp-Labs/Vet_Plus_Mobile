import 'package:flutter/foundation.dart';

import '../../models/breed_catalog.dart';
import '../https_get.dart';

/// Fonte da lista de raças publicada.
abstract interface class PublishedBreedSource {
  /// A lista publicada, ou `null` se não deu para baixar ou ela é inválida.
  Future<BreedCatalog?> latest();
}

/// Baixa o `breeds.json` do site do Vet Plus. É só um `GET`: nada do aparelho
/// nem do rebanho vai junto (spec 013, FR-004).
class HttpBreedSource implements PublishedBreedSource {
  HttpBreedSource(
    this.url, {
    this.officialOnly = true,
    this.timeout = const Duration(seconds: 10),
  });

  final Uri url;
  final bool officialOnly;
  final Duration timeout;

  static const maxBytes = 512 * 1024;

  @override
  Future<BreedCatalog?> latest() async {
    try {
      final text = await readHttpsText(
        url,
        allowHttp: !officialOnly,
        maxBytes: maxBytes,
        timeout: timeout,
      );
      return BreedCatalog.parse(text);
    } catch (error) {
      // Sem internet, site fora do ar ou lista estranha: segue com a atual.
      debugPrint('Breed list check failed: $error');
      return null;
    }
  }
}
