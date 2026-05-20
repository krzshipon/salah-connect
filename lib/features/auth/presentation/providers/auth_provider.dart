import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/usecases/sign_in.dart';
import '../../domain/usecases/sign_up.dart';
import '../../domain/usecases/get_current_profile.dart';
import '../../domain/usecases/get_partner_profile.dart';
import '../../domain/usecases/save_profile.dart';
import '../../domain/usecases/sign_out.dart';
import '../../domain/usecases/unpair.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthProvider extends ChangeNotifier {
  final SignIn _signIn;
  final SignUp _signUp;
  final GetCurrentProfile _getCurrentProfile;
  final GetPartnerProfile _getPartnerProfile;
  final SaveProfile _saveProfile;
  final SignOut _signOut;
  final Unpair _unpair;

  AuthStatus _status = AuthStatus.initial;
  UserProfile? _profile;
  UserProfile? _partnerProfile;
  String? _errorMessage;

  AuthProvider({
    required SignIn signIn,
    required SignUp signUp,
    required GetCurrentProfile getCurrentProfile,
    required GetPartnerProfile getPartnerProfile,
    required SaveProfile saveProfile,
    required SignOut signOut,
    required Unpair unpair,
  })  : _signIn = signIn,
        _signUp = signUp,
        _getCurrentProfile = getCurrentProfile,
        _getPartnerProfile = getPartnerProfile,
        _saveProfile = saveProfile,
        _signOut = signOut,
        _unpair = unpair;

  AuthStatus get status => _status;
  UserProfile? get profile => _profile;
  /// The partner's full profile (name, id, etc.) — null until paired.
  UserProfile? get partnerProfile => _partnerProfile;
  /// Convenience: partner's Supabase user ID, or empty string.
  String get partnerId => _partnerProfile?.id ?? '';
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _status == AuthStatus.authenticated;

  /// Called on app startup to restore session.
  Future<void> checkSession() async {
    debugPrint('[PROVIDER] checkSession() start');
    _status = AuthStatus.loading;
    notifyListeners();
    try {
      final session = Supabase.instance.client.auth.currentSession;
      debugPrint('[PROVIDER] checkSession: session=${session != null ? "exists" : "null"}');
      if (session == null) {
        _status = AuthStatus.unauthenticated;
        debugPrint('[PROVIDER] checkSession: → unauthenticated (no session)');
      } else {
        _profile = await _getCurrentProfile.call();
        _status = AuthStatus.authenticated;
        debugPrint('[PROVIDER] checkSession: → authenticated, profile=${_profile?.id}, displayName="${_profile?.displayName}", pairId=${_profile?.pairId}');
        await _loadPartner();
      }
    } catch (e) {
      debugPrint('[PROVIDER] checkSession: EXCEPTION → unauthenticated: $e');
      _status = AuthStatus.unauthenticated;
    }
    debugPrint('[PROVIDER] checkSession done. status=$_status');
    notifyListeners();
  }

  Future<void> signIn(String email, String password) async {
    debugPrint('[PROVIDER] signIn() start');
    _setLoading();
    try {
      _profile = await _signIn.call(email, password);
      _status = AuthStatus.authenticated;
      debugPrint('[PROVIDER] signIn: success. profile=${_profile?.id}, displayName="${_profile?.displayName}", pairId=${_profile?.pairId}');
      await _loadPartner();
    } catch (e) {
      debugPrint('[PROVIDER] signIn: EXCEPTION: $e');
      _setError(e);
    }
    debugPrint('[PROVIDER] signIn done. status=$_status, errorMessage=$_errorMessage');
    notifyListeners();
  }

  Future<void> signUp(String email, String password) async {
    debugPrint('[PROVIDER] signUp() start');
    _setLoading();
    try {
      _profile = await _signUp.call(email, password);
      final session = Supabase.instance.client.auth.currentSession;
      debugPrint('[PROVIDER] signUp: auth done. session=${session != null}, profile=${_profile?.id}');
      if (session == null) {
        _profile = null;
        _status = AuthStatus.unauthenticated;
        _errorMessage = 'Account created! Check your email to confirm,\nthen sign in.';
        debugPrint('[PROVIDER] signUp: email confirmation required, staying unauthenticated');
      } else {
        _status = AuthStatus.authenticated;
        debugPrint('[PROVIDER] signUp: session exists → authenticated');
      }
    } catch (e) {
      debugPrint('[PROVIDER] signUp: EXCEPTION: $e');
      _setError(e);
    }
    debugPrint('[PROVIDER] signUp done. status=$_status');
    notifyListeners();
  }

  Future<void> saveProfile(UserProfile profile) async {
    debugPrint('[PROVIDER] saveProfile() displayName="${profile.displayName}", pairId=${profile.pairId}');
    try {
      await _saveProfile.call(profile);
      _profile = profile;
      debugPrint('[PROVIDER] saveProfile: success');
      notifyListeners();
    } catch (e) {
      debugPrint('[PROVIDER] saveProfile: EXCEPTION: $e');
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  /// Call this after pairing is complete so the provider immediately knows
  /// the partner's userId and triggers a router refresh.
  Future<void> reloadAfterPairing() async {
    try {
      _profile = await _getCurrentProfile.call();
      await _loadPartner();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> updateLocalImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (picked == null || _profile == null) return;

    debugPrint('[PROVIDER] updateLocalImage: selected ${picked.path}');
    _status = AuthStatus.loading;
    notifyListeners();

    try {
      final client = Supabase.instance.client;
      final file = File(picked.path);
      final fileExt = picked.path.split('.').last;
      final fileName = 'avatar.$fileExt';
      final storagePath = '${_profile!.id}/$fileName';

      debugPrint('[PROVIDER] updateLocalImage: uploading to storage avatars/$storagePath...');
      await client.storage.from('avatars').upload(
        storagePath,
        file,
        fileOptions: const FileOptions(upsert: true),
      );

      final avatarUrl = client.storage.from('avatars').getPublicUrl(storagePath);
      debugPrint('[PROVIDER] updateLocalImage: publicUrl=$avatarUrl');

      final updated = _profile!.copyWith(
        localImagePath: picked.path,
        avatarUrl: avatarUrl,
      );
      await saveProfile(updated);
      _status = AuthStatus.authenticated;
      notifyListeners();
    } catch (e) {
      debugPrint('[PROVIDER] updateLocalImage: FAILED: $e');
      _errorMessage = 'Failed to upload avatar: ${e.toString()}';
      _status = AuthStatus.authenticated;
      notifyListeners();
    }
  }

  Future<void> unpair() async {
    debugPrint('[PROVIDER] unpair() start');
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      await _unpair.call();
      debugPrint('[PROVIDER] unpair: success, reloading session...');
      // Reload profile to reflect being unpaired (which clears pair_id)
      _profile = await _getCurrentProfile.call();
      _partnerProfile = null;
      _status = AuthStatus.authenticated;
    } catch (e) {
      debugPrint('[PROVIDER] unpair: FAILED: $e');
      _errorMessage = e.toString();
      _status = AuthStatus.authenticated;
    }
    notifyListeners();
  }

  Future<void> signOut() async {
    await _signOut.call();
    _profile = null;
    _partnerProfile = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // ── Private helpers ──────────────────────────────────────────────────────

  /// Loads the partner profile if we are paired. Safe to call any time.
  Future<void> _loadPartner() async {
    final p = _profile;
    debugPrint('[PROVIDER] _loadPartner: profile=${p?.id}, isPaired=${p?.isPaired}, pairId=${p?.pairId}');
    if (p == null || !p.isPaired) {
      _partnerProfile = null;
      debugPrint('[PROVIDER] _loadPartner: not paired, skipping');
      return;
    }
    try {
      _partnerProfile = await _getPartnerProfile.call(p.pairId!, p.id);
      debugPrint('[PROVIDER] _loadPartner: partner=${_partnerProfile?.id}, name="${_partnerProfile?.displayName}"');
    } catch (e) {
      debugPrint('[PROVIDER] _loadPartner: FAILED: $e');
      _partnerProfile = null;
    }
  }

  void _setLoading() {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();
  }

  void _setError(Object e) {
    // Extract the real message from AuthException, not toString()
    final raw = e is AuthException ? e.message : e.toString();
    _errorMessage = _friendlyError(raw);
    // Only switch to error status if we weren't already authenticated.
    // This keeps the router from redirecting an authenticated user to /login
    // just because a non-critical operation failed.
    if (_status != AuthStatus.authenticated) {
      _status = AuthStatus.error;
    }
  }

  String _friendlyError(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('invalid login') || lower.contains('invalid credentials')) {
      return 'Invalid email or password.';
    }
    if (lower.contains('already registered') || lower.contains('user already registered')) {
      return 'Email already in use. Try signing in.';
    }
    if (lower.contains('password should') || lower.contains('weak password')) {
      return 'Password must be at least 6 characters.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Please confirm your email first, then sign in.';
    }
    if (lower.contains('network') || lower.contains('socket')) {
      return 'No internet connection. Check your network.';
    }
    if (lower.contains('infinite recursion') || lower.contains('42p17')) {
      return '⚠️ Supabase RLS Error: Your "profiles" table has a recursive\n'
          'policy. Fix it in Supabase → Authentication → Policies.\n'
          'See the docs/RLS_FIX.md file for the correct SQL.';
    }
    // Debug: surface the raw message so issues are visible
    return 'Error: $raw';
  }
}
