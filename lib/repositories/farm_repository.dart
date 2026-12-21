import '../models/farm.dart';
import '../models/herd.dart';

abstract interface class FarmRepository {
  Future<Farm> createFarm(FarmCreate farm, Author owner);

  /// Fazendas do perfil, em ordem alfabética.
  Future<List<Farm>> listFarms(String ownerProfileId);
}
