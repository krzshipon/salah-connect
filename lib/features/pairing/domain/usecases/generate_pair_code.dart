import '../repositories/pairing_repository.dart';

class GeneratePairCode {
  final PairingRepository repository;
  const GeneratePairCode(this.repository);

  Future<String> call() => repository.generatePairCode();
}
