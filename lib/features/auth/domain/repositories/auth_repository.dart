import '../entities/user_profile.dart';

/// Contract that data layer must fulfil for auth operations.
abstract class AuthRepository {
  /// Sign up with email and password. Returns the new [UserProfile].
  Future<UserProfile> signUp(String email, String password);

  /// Sign in with email and password. Returns the [UserProfile].
  Future<UserProfile> signIn(String email, String password);

  /// Returns the currently authenticated user's profile, or null.
  Future<UserProfile?> getCurrentProfile();

  /// Returns the partner's profile given the shared pair_id and my user id.
  Future<UserProfile?> getPartnerProfile(String pairId, String myId);

  /// Upserts [profile] data to the profiles table.
  Future<void> saveProfile(UserProfile profile);

  /// Unpairs the accountability partnership.
  Future<void> unpair();

  /// Signs the current user out.
  Future<void> signOut();
}
