/// Domain entity representing a user's profile.
class UserProfile {
  final String id;
  final String email;
  final String displayName;
  final String? pairId;
  final String? localImagePath;
  final String? avatarUrl;

  const UserProfile({
    required this.id,
    required this.email,
    required this.displayName,
    this.pairId,
    this.localImagePath,
    this.avatarUrl,
  });

  /// True only when both users have linked via a shared UUID.
  /// A raw 6-char pair code (the generated invite code) does NOT count as
  /// paired — the user must wait for their partner to join first.
  bool get isPaired => pairId != null && pairId!.length > 8;

  /// True when this user has generated a pair code but no partner has joined.
  bool get isWaitingForPartner =>
      pairId != null && pairId!.length <= 8 && pairId!.isNotEmpty;

  UserProfile copyWith({
    String? id,
    String? email,
    String? displayName,
    String? pairId,
    String? localImagePath,
    String? avatarUrl,
  }) {
    return UserProfile(
      id: id ?? this.id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      pairId: pairId ?? this.pairId,
      localImagePath: localImagePath ?? this.localImagePath,
      avatarUrl: avatarUrl ?? this.avatarUrl,
    );
  }
}
