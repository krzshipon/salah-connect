import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../domain/entities/salah_log.dart';
import '../models/salah_log_model.dart';

class SalahDataSource {
  final SupabaseClient _client;
  SalahDataSource(this._client);

  /// Returns a real-time stream of logs for a specific date for both users in a pair.
  Stream<List<SalahLog>> watchLogsForDate(String pairId, DateTime date) {
    final dateStr = date.toIso8601String().split('T').first;

    return _client
        .from('salah_logs')
        .stream(primaryKey: ['id'])
        .eq('log_date', dateStr)
        .map((rows) {
          // Filter to only users in this pair (RLS handles security)
          return rows
              .map((r) => SalahLogModel.fromJson(r))
              .toList();
        });
  }

  Future<void> logWaqt(String userId, WaqtName waqt, DateTime date) async {
    final today = date.toIso8601String().split('T').first;

    // Check if a log already exists for this waqt today
    final existing = await _client
        .from('salah_logs')
        .select()
        .eq('user_id', userId)
        .eq('waqt_name', waqt.name)
        .eq('log_date', today)
        .maybeSingle();

    if (existing != null) return; // Already logged, no duplicate

    await _client.from('salah_logs').insert({
      'id': const Uuid().v4(),
      'user_id': userId,
      'waqt_name': waqt.name,
      'log_date': today,
      'status': 'pending',
    });
  }

  Future<void> verifyWaqt(String logId) async {
    await _client
        .from('salah_logs')
        .update({'status': 'verified'})
        .eq('id', logId);
  }

  Future<void> deleteWaqt(String logId) async {
    await _client
        .from('salah_logs')
        .delete()
        .eq('id', logId);
  }

  Future<List<SalahLog>> getLogsForRange(
      String pairId, DateTime from, DateTime to) async {
    final fromStr = from.toIso8601String().split('T').first;
    final toStr = to.toIso8601String().split('T').first;

    final data = await _client
        .from('salah_logs')
        .select()
        .gte('log_date', fromStr)
        .lte('log_date', toStr)
        .order('log_date', ascending: true);

    return data.map((r) => SalahLogModel.fromJson(r)).toList();
  }
}
