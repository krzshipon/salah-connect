import '../entities/user_profile.dart';
import '../repositories/auth_repository.dart';

class SignUp {
  final AuthRepository repository;
  const SignUp(this.repository);

  Future<UserProfile> call(String email, String password) =>
      repository.signUp(email, password);
}
