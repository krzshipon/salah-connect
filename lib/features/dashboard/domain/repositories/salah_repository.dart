import '../entities/salah_log.dart';

/// Contract for Salah log data operations.
abstract class SalahRepository {
  /// Returns a real-time stream of logs for a specific date for both the current user and their partner.
  Stream<List<SalahLog>> watchLogsForDate(String pairId, DateTime date);

  /// Logs a waqt for the current user (sets status → pending).
  Future<void> logWaqt(String userId, WaqtName waqt, DateTime date);

  /// Verifies a partner's waqt (sets status → verified).
  Future<void> verifyWaqt(String logId);

  /// Deletes a user's own pending prayer (unlog).
  Future<void> deleteWaqt(String logId);

  /// Returns logs for a given date range (used by reports).
  Future<List<SalahLog>> getLogsForRange(
      String pairId, DateTime from, DateTime to);
}
