import 'package:flutter/foundation.dart';

import '../../repositories/breed_catalog_store.dart';
import 'http_breed_source.dart';

/// Procura uma lista de raças mais nova no site e a aplica, em silêncio.
class BreedUpdateController {
  const BreedUpdateController({required this.source, required this.store});

  final PublishedBreedSource source;
  final BreedCatalogStore store;

  Future<void> check() async {
    try {
      final catalog = await source.latest();
      if (catalog != null) await store.apply(catalog);
    } catch (error) {
      debugPrint('Breed list update failed: $error');
    }
  }
}
