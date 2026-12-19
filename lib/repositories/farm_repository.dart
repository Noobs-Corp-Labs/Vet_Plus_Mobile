import '../models/farm.dart';

abstract interface class FarmRepository {
  Future<Farm> createFarm(FarmCreate farm, String ownerProfileId);

  Future<Farm?> getFarmForProfile(String ownerProfileId);
}
