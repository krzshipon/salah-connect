import '../../domain/repositories/pairing_repository.dart';
import '../datasources/pairing_data_source.dart';

class PairingRepositoryImpl implements PairingRepository {
  final PairingDataSource dataSource;
  PairingRepositoryImpl(this.dataSource);

  @override
  Future<String> generatePairCode() => dataSource.generatePairCode();

  @override
  Future<void> joinWithPairCode(String code) =>
      dataSource.joinWithPairCode(code);

  @override
  Future<String?> getMyPairCode() => dataSource.getMyPairCode();
}
