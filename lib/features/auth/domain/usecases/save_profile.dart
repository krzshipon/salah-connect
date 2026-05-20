import '../entities/user_profile.dart';
import '../repositories/auth_repository.dart';

class SaveProfile {
  final AuthRepository repository;
  const SaveProfile(this.repository);

  Future<void> call(UserProfile profile) => repository.saveProfile(profile);
}
