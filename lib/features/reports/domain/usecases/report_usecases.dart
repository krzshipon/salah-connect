import 'package:intl/intl.dart';
import 'package:salah_connect/features/dashboard/domain/entities/salah_log.dart';
import 'package:salah_connect/features/dashboard/domain/repositories/salah_repository.dart';

// ─── Models ──────────────────────────────────────────────────────────────────

/// Per-day stats for both users in the pair.
class DayStats {
  final int myVerified;
  final int partnerVerified;
  const DayStats(this.myVerified, this.partnerVerified);
}

/// Weekly comparison: 7 days of side-by-side verified counts.
class WeeklyStats {
  /// date string → DayStats (both users)
  final Map<String, DayStats> daily;
  final int myTotal;
  final int partnerTotal;
  final int myStreak;
  final int partnerStreak;
  final String partnerName;

  const WeeklyStats({
    required this.daily,
    required this.myTotal,
    required this.partnerTotal,
    required this.myStreak,
    required this.partnerStreak,
    required this.partnerName,
  });
}

/// Monthly comparison: per-day sync status for the calendar.
class DayCalendarStatus {
  final bool meVerifiedAll;      // I verified all 5
  final bool partnerVerifiedAll; // partner verified all 5
  const DayCalendarStatus({
    required this.meVerifiedAll,
    required this.partnerVerifiedAll,
  });
  bool get bothVerifiedAll => meVerifiedAll && partnerVerifiedAll;
}

class MonthlyStats {
  /// date string → DayCalendarStatus
  final Map<String, DayCalendarStatus> daily;
  final int myMonthTotal;
  final int partnerMonthTotal;
  final int syncDays; // days both verified all 5
  final String partnerName;

  const MonthlyStats({
    required this.daily,
    required this.myMonthTotal,
    required this.partnerMonthTotal,
    required this.syncDays,
    required this.partnerName,
  });
}

// ─── Helpers ─────────────────────────────────────────────────────────────────

int _streak(Map<String, DayStats> daily, bool Function(DayStats) test) {
  final sorted = daily.keys.toList()..sort();
  int streak = 0;
  for (final d in sorted.reversed) {
    if (test(daily[d]!)) {
      streak++;
    } else {
      break;
    }
  }
  return streak;
}

// ─── Use Cases ───────────────────────────────────────────────────────────────

class GetWeeklyReport {
  final SalahRepository repository;
  const GetWeeklyReport(this.repository);

  Future<WeeklyStats> call(
      String pairId, String myId, String partnerId, String partnerName) async {
    final now = DateTime.now();
    final from = now.subtract(const Duration(days: 6));
    final logs = await repository.getLogsForRange(pairId, from, now);

    final fmt = DateFormat('yyyy-MM-dd');
    final Map<String, DayStats> daily = {};

    for (var i = 0; i < 7; i++) {
      final day = from.add(Duration(days: i));
      final dateStr = fmt.format(day);
      final dayLogs = logs.where((l) => fmt.format(l.logDate) == dateStr);
      daily[dateStr] = DayStats(
        dayLogs
            .where((l) => l.userId == myId && l.status == SalahStatus.verified)
            .length,
        dayLogs
            .where((l) =>
                l.userId == partnerId && l.status == SalahStatus.verified)
            .length,
      );
    }

    final myTotal = daily.values.fold(0, (s, d) => s + d.myVerified);
    final partnerTotal = daily.values.fold(0, (s, d) => s + d.partnerVerified);

    return WeeklyStats(
      daily: daily,
      myTotal: myTotal,
      partnerTotal: partnerTotal,
      myStreak: _streak(daily, (d) => d.myVerified >= 5),
      partnerStreak: _streak(daily, (d) => d.partnerVerified >= 5),
      partnerName: partnerName,
    );
  }
}

class GetMonthlyReport {
  final SalahRepository repository;
  const GetMonthlyReport(this.repository);

  Future<MonthlyStats> call(String pairId, String myId, String partnerId,
      String partnerName, int year, int month) async {
    final from = DateTime(year, month, 1);
    final to = DateTime(year, month + 1, 0);
    final logs = await repository.getLogsForRange(pairId, from, to);

    final fmt = DateFormat('yyyy-MM-dd');
    final Map<String, DayCalendarStatus> daily = {};

    // Group by date
    final Map<String, List<SalahLog>> byDate = {};
    for (final log in logs) {
      byDate.putIfAbsent(fmt.format(log.logDate), () => []).add(log);
    }

    int myTotal = 0, partnerTotal = 0, syncDays = 0;

    for (final entry in byDate.entries) {
      final dayLogs = entry.value;
      final myVerified =
          dayLogs.where((l) => l.userId == myId && l.status == SalahStatus.verified).length;
      final partnerVerified =
          dayLogs.where((l) => l.userId == partnerId && l.status == SalahStatus.verified).length;
      myTotal += myVerified;
      partnerTotal += partnerVerified;
      final status = DayCalendarStatus(
        meVerifiedAll: myVerified >= 5,
        partnerVerifiedAll: partnerVerified >= 5,
      );
      daily[entry.key] = status;
      if (status.bothVerifiedAll) syncDays++;
    }

    return MonthlyStats(
      daily: daily,
      myMonthTotal: myTotal,
      partnerMonthTotal: partnerTotal,
      syncDays: syncDays,
      partnerName: partnerName,
    );
  }
}
