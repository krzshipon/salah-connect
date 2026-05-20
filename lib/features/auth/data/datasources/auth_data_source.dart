import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_profile_model.dart';

/// Handles all Supabase auth + profile DB operations.
class AuthRemoteDataSource {
  final SupabaseClient _client;

  AuthRemoteDataSource(this._client);

  Future<UserProfileModel> signUp(String email, String password) async {
    debugPrint('[AUTH] signUp() called for $email');
    final response = await _client.auth.signUp(
      email: email,
      password: password,
    );

    final user = response.user;
    debugPrint('[AUTH] signUp response: user=${user?.id}, session=${response.session != null}');

    if (user == null) {
      debugPrint('[AUTH] signUp FAILED — user is null');
      throw const AuthException('Sign-up failed. Please try again.');
    }

    final model = UserProfileModel(
      id: user.id,
      email: user.email ?? email,
      displayName: '',
    );

    if (response.session != null) {
      debugPrint('[AUTH] signUp: session exists, upserting profile row...');
      try {
        await _client.from('profiles').upsert(model.toJson());
        debugPrint('[AUTH] signUp: profile upserted successfully');
      } catch (e) {
        debugPrint('[AUTH] signUp: profile upsert FAILED (non-fatal): $e');
      }
    } else {
      debugPrint('[AUTH] signUp: no session (email confirmation required), skipping upsert');
    }

    return model;
  }

  Future<UserProfileModel> signIn(String email, String password) async {
    debugPrint('[AUTH] signIn() called for $email');
    final response = await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    final user = response.user;
    debugPrint('[AUTH] signIn auth response: user=${user?.id}, session=${response.session != null}');

    if (user == null) {
      debugPrint('[AUTH] signIn FAILED — user is null after signInWithPassword');
      throw const AuthException('Invalid login credentials');
    }

    debugPrint('[AUTH] signIn: auth succeeded, fetching profile from DB...');
    try {
      final data = await _client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      debugPrint('[AUTH] signIn: profiles query returned: ${data ?? "null (no row)"}');

      if (data != null) {
        final model = UserProfileModel.fromJson(data);
        debugPrint('[AUTH] signIn: profile loaded — displayName="${model.displayName}", pairId=${model.pairId}');
        return model;
      }

      debugPrint('[AUTH] signIn: no profile row found, creating one...');
      final model = UserProfileModel(
        id: user.id,
        email: user.email ?? email,
        displayName: '',
      );
      await _client.from('profiles').upsert(model.toJson());
      debugPrint('[AUTH] signIn: new profile row created');
      return model;
    } on AuthException {
      rethrow;
    } catch (e) {
      debugPrint('[AUTH] signIn: DB fetch FAILED (RLS or network): $e');
      debugPrint('[AUTH] signIn: returning minimal fallback profile for user ${user.id}');
      return UserProfileModel(
        id: user.id,
        email: user.email ?? email,
        displayName: '',
      );
    }
  }

  Future<UserProfileModel?> getCurrentProfile() async {
    debugPrint('[AUTH] getCurrentProfile() called');
    final user = _client.auth.currentUser;
    if (user == null) {
      debugPrint('[AUTH] getCurrentProfile: no currentUser (not logged in)');
      return null;
    }
    debugPrint('[AUTH] getCurrentProfile: currentUser=${user.id}');

    try {
      final data = await _client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      debugPrint('[AUTH] getCurrentProfile: DB result=${data ?? "null"}');

      if (data != null) {
        final model = UserProfileModel.fromJson(data);
        debugPrint('[AUTH] getCurrentProfile: displayName="${model.displayName}", pairId=${model.pairId}');
        return model;
      }

      // No profile row found — this happens when the user signed up while
      // RLS was blocking the upsert. Create the row now.
      debugPrint('[AUTH] getCurrentProfile: no row found, creating one now...');
      final model = UserProfileModel(
        id: user.id,
        email: user.email ?? '',
        displayName: '',
      );
      try {
        await _client.from('profiles').upsert(model.toJson());
        debugPrint('[AUTH] getCurrentProfile: profile row created');
      } catch (e) {
        debugPrint('[AUTH] getCurrentProfile: upsert FAILED (non-fatal): $e');
      }
      return model;
    } catch (e) {
      debugPrint('[AUTH] getCurrentProfile: DB query FAILED: $e');
      debugPrint('[AUTH] getCurrentProfile: returning fallback profile');
      return UserProfileModel(
        id: user.id,
        email: user.email ?? '',
        displayName: '',
      );
    }
  }

  /// Returns the partner's profile for users in the same pair.
  Future<UserProfileModel?> getPartnerProfile(String pairId, String myId) async {
    final data = await _client
        .from('profiles')
        .select()
        .eq('pair_id', pairId)
        .neq('id', myId)
        .maybeSingle();

    if (data == null) return null;
    return UserProfileModel.fromJson(data);
  }

  Future<void> saveProfile(UserProfileModel model) async {
    await _client.from('profiles').upsert(model.toJson());
  }

  Future<void> unpair() async {
    debugPrint('[AUTH] unpair() called');
    await _client.rpc('unpair_users');
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }
}

/// Handles local device storage (profile image path).
class AuthLocalDataSource {
  static const _imagePathKey = 'profile_image_path';

  Future<String?> getLocalImagePath() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_imagePathKey);
  }

  Future<void> saveLocalImagePath(String path) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_imagePathKey, path);
  }
}
