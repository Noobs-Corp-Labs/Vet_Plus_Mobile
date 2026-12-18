import '../models/user.dart';

abstract interface class LocalProfileRepository {
  Future<List<UserResponse>> listLocalProfiles();
}
