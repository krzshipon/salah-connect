import '../entities/user_profile.dart';
import '../repositories/auth_repository.dart';

class GetCurrentProfile {
  final AuthRepository repository;
  const GetCurrentProfile(this.repository);

  Future<UserProfile?> call() => repository.getCurrentProfile();
}
