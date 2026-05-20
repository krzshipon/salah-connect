import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PairingDataSource {
  final SupabaseClient _client;
  PairingDataSource(this._client);

  Future<String> generatePairCode() async {
    final userId = _client.auth.currentUser!.id;
    // Generate a random 6-char alphanumeric code
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final rng = Random.secure();
    final pairId = List.generate(6, (_) => chars[rng.nextInt(chars.length)]).join();
    debugPrint('[PAIRING] generatePairCode: code=$pairId');
    final expiresAt = DateTime.now().add(const Duration(minutes: 15)).toUtc().toIso8601String();
    await _client.from('profiles').update({
      'pair_id': pairId,
      'pair_code_expires_at': expiresAt,
    }).eq('id', userId);
    return pairId;
  }

  Future<String?> getMyPairCode() async {
    final userId = _client.auth.currentUser!.id;
    final data = await _client
        .from('profiles')
        .select('pair_id')
        .eq('id', userId)
        .maybeSingle();
    return data?['pair_id'] as String?;
  }

  Future<void> joinWithPairCode(String code) async {
    debugPrint('[PAIRING] joinWithPairCode: code=$code');
    // Call a SECURITY DEFINER RPC so it can update BOTH users' profiles.
    // Direct UPDATE would be blocked by RLS for the partner's row.
    try {
      await _client.rpc('join_pair', params: {'pair_code': code});
      debugPrint('[PAIRING] joinWithPairCode: RPC succeeded');
    } catch (e) {
      debugPrint('[PAIRING] joinWithPairCode: FAILED: $e');
      rethrow;
    }
  }
}
