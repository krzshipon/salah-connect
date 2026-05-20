import '../entities/user_profile.dart';
import '../repositories/auth_repository.dart';

class GetPartnerProfile {
  final AuthRepository repository;
  const GetPartnerProfile(this.repository);

  Future<UserProfile?> call(String pairId, String myId) =>
      repository.getPartnerProfile(pairId, myId);
}
