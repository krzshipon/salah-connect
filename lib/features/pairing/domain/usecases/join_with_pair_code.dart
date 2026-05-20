import '../repositories/pairing_repository.dart';

class JoinWithPairCode {
  final PairingRepository repository;
  const JoinWithPairCode(this.repository);

  Future<void> call(String code) => repository.joinWithPairCode(code);
}
