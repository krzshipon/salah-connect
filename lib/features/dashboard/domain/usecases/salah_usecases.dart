import '../entities/salah_log.dart';
import '../repositories/salah_repository.dart';

class WatchLogsForDate {
  final SalahRepository repository;
  const WatchLogsForDate(this.repository);

  Stream<List<SalahLog>> call(String pairId, DateTime date) =>
      repository.watchLogsForDate(pairId, date);
}

class LogWaqt {
  final SalahRepository repository;
  const LogWaqt(this.repository);

  Future<void> call(String userId, WaqtName waqt, DateTime date) =>
      repository.logWaqt(userId, waqt, date);
}

class VerifyWaqt {
  final SalahRepository repository;
  const VerifyWaqt(this.repository);

  Future<void> call(String logId) => repository.verifyWaqt(logId);
}

class DeleteWaqt {
  final SalahRepository repository;
  const DeleteWaqt(this.repository);

  Future<void> call(String logId) => repository.deleteWaqt(logId);
}
