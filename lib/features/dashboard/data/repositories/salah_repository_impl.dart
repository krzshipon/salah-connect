import '../../domain/entities/salah_log.dart';
import '../../domain/repositories/salah_repository.dart';
import '../datasources/salah_data_source.dart';

class SalahRepositoryImpl implements SalahRepository {
  final SalahDataSource dataSource;
  SalahRepositoryImpl(this.dataSource);

  @override
  Stream<List<SalahLog>> watchLogsForDate(String pairId, DateTime date) =>
      dataSource.watchLogsForDate(pairId, date);

  @override
  Future<void> logWaqt(String userId, WaqtName waqt, DateTime date) =>
      dataSource.logWaqt(userId, waqt, date);

  @override
  Future<void> verifyWaqt(String logId) => dataSource.verifyWaqt(logId);

  @override
  Future<void> deleteWaqt(String logId) => dataSource.deleteWaqt(logId);

  @override
  Future<List<SalahLog>> getLogsForRange(
          String pairId, DateTime from, DateTime to) =>
      dataSource.getLogsForRange(pairId, from, to);
}
