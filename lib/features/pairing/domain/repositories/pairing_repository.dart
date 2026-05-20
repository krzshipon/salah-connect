/// Contract for pairing two user accounts via a 6-digit code.
abstract class PairingRepository {
  /// Generates a new pair code and stores it in the current user's profile.
  /// Returns the generated 6-character alphanumeric code.
  Future<String> generatePairCode();

  /// Finds the user with [code] as their pair_id prefix and links both accounts.
  Future<void> joinWithPairCode(String code);

  /// Returns the current user's pair code if they generated one.
  Future<String?> getMyPairCode();
}
