import '../entities/user_profile.dart';
import '../repositories/auth_repository.dart';

class SignIn {
  final AuthRepository repository;
  const SignIn(this.repository);

  Future<UserProfile> call(String email, String password) =>
      repository.signIn(email, password);
}
