import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../domain/entities/salah_log.dart';
import '../../domain/usecases/salah_usecases.dart';

class DashboardProvider extends ChangeNotifier {
  final WatchLogsForDate _watchLogsForDate;
  final LogWaqt _logWaqt;
  final VerifyWaqt _verifyWaqt;
  final DeleteWaqt _deleteWaqt;

  DashboardProvider({
    required WatchLogsForDate watchLogsForDate,
    required LogWaqt logWaqt,
    required VerifyWaqt verifyWaqt,
    required DeleteWaqt deleteWaqt,
  })  : _watchLogsForDate = watchLogsForDate,
        _logWaqt = logWaqt,
        _verifyWaqt = verifyWaqt,
        _deleteWaqt = deleteWaqt;

  List<SalahLog> _logs = [];
  bool _loading = false;
  String? _errorMessage;
  StreamSubscription<List<SalahLog>>? _subscription;
  String? _watchingPairId; // persists across tab changes
  DateTime _selectedDate = DateTime.now();

  List<SalahLog> get logs => _logs;
  bool get loading => _loading;
  String? get errorMessage => _errorMessage;
  DateTime get selectedDate => _selectedDate;

  void setSelectedDate(DateTime date, {required String pairId, required String userId}) {
    debugPrint('[DASHBOARD] setSelectedDate: $date');
    _selectedDate = date;
    startWatching(pairId, userId: userId);
  }

  void startWatching(String pairId, {required String userId}) {
    // Compound key: same pairId but DIFFERENT user or Date means stale optimistic
    // entries from the previous session must be cleared and stream restarted.
    final dateStr = _selectedDate.toIso8601String().split('T').first;
    final key = '$pairId:$userId:$dateStr';
    if (_watchingPairId == key && _subscription != null) {
      debugPrint('[DASHBOARD] startWatching: already watching $key, skip');
      return;
    }
    debugPrint('[DASHBOARD] startWatching pairId=$pairId userId=$userId date=$dateStr');
    _subscription?.cancel();
    _watchingPairId = key;
    _logs = []; // clear any stale optimistic entries from previous session
    _loading = true;
    _errorMessage = null;
    notifyListeners();

    _subscription = _watchLogsForDate.call(pairId, _selectedDate).listen(
      (newLogs) {
        debugPrint('[DASHBOARD] stream emitted ${newLogs.length} logs');
        _logs = newLogs;
        _loading = false;
        notifyListeners();
      },
      onError: (e) {
        debugPrint('[DASHBOARD] stream error: $e');
        _errorMessage = 'Could not load prayers: ${e.toString()}';
        _loading = false;
        notifyListeners();
      },
    );
  }

  /// Returns logs for a specific user.
  List<SalahLog> logsForUser(String userId) =>
      _logs.where((l) => l.userId == userId).toList();

  /// Returns the log for a given waqt + user, or null if unlogged.
  SalahLog? logFor(String userId, WaqtName waqt) {
    try {
      return _logs.firstWhere(
        (l) => l.userId == userId && l.waqtName == waqt,
      );
    } catch (_) {
      return null;
    }
  }

  /// Count of verified prayers for a user on the selected date.
  int verifiedCount(String userId) => logsForUser(userId)
      .where((l) => l.status == SalahStatus.verified)
      .length;

  /// Log my own prayer — optimistic update for instant UI feedback.
  Future<void> logWaqt(String myUserId, WaqtName waqt) async {
    // Optimistic: add a temp log immediately
    final tempId = 'temp_${DateTime.now().millisecondsSinceEpoch}';
    final tempLog = SalahLog(
      id: tempId,
      userId: myUserId,
      waqtName: waqt,
      logDate: _selectedDate,
      status: SalahStatus.pending,
    );
    _logs = [..._logs, tempLog];
    notifyListeners();

    try {
      await _logWaqt.call(myUserId, waqt, _selectedDate);
      debugPrint('[DASHBOARD] logWaqt success: ${waqt.name} for $_selectedDate');
      // Stream will replace tempLog with the real row from DB
    } catch (e) {
      debugPrint('[DASHBOARD] logWaqt FAILED: $e');
      // Rollback
      _logs = _logs.where((l) => l.id != tempId).toList();
      _errorMessage = 'Could not log prayer: ${e.toString()}';
      notifyListeners();
    }
  }

  /// Verify partner's pending prayer — optimistic update.
  Future<void> verifyWaqt(String logId) async {
    final snapshot = List<SalahLog>.from(_logs);
    _logs = _logs.map((l) {
      if (l.id != logId) return l;
      return SalahLog(
        id: l.id,
        userId: l.userId,
        waqtName: l.waqtName,
        logDate: l.logDate,
        status: SalahStatus.verified,
      );
    }).toList();
    notifyListeners();

    try {
      await _verifyWaqt.call(logId);
      debugPrint('[DASHBOARD] verifyWaqt success: $logId');
    } catch (e) {
      debugPrint('[DASHBOARD] verifyWaqt FAILED: $e');
      _logs = snapshot;
      _errorMessage = 'Could not verify prayer: ${e.toString()}';
      notifyListeners();
    }
  }

  /// Delete (unlog) my own pending prayer — optimistic update.
  Future<void> deleteWaqt(String logId) async {
    final snapshot = List<SalahLog>.from(_logs);
    _logs = _logs.where((l) => l.id != logId).toList();
    notifyListeners();

    try {
      await _deleteWaqt.call(logId);
      debugPrint('[DASHBOARD] deleteWaqt success: $logId');
    } catch (e) {
      debugPrint('[DASHBOARD] deleteWaqt FAILED: $e');
      _logs = snapshot;
      _errorMessage = 'Could not remove prayer: ${e.toString()}';
      notifyListeners();
    }
  }

  /// Pull-to-refresh reconnect resilience method.
  Future<void> refreshData({required String pairId, required String userId}) async {
    debugPrint('[DASHBOARD] refreshData: resetting stream key to force reconnect');
    _watchingPairId = null;
    startWatching(pairId, userId: userId);
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
