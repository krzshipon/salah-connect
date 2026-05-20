import '../repositories/auth_repository.dart';

class Unpair {
  final AuthRepository repository;
  const Unpair(this.repository);

  Future<void> call() => repository.unpair();
}
