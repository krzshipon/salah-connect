import '../../domain/entities/user_profile.dart';

/// DTO that maps between Supabase JSON and the [UserProfile] domain entity.
class UserProfileModel extends UserProfile {
  const UserProfileModel({
    required super.id,
    required super.email,
    required super.displayName,
    super.pairId,
    super.localImagePath,
  });

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    return UserProfileModel(
      id: json['id'] as String,
      email: json['email'] as String? ?? '',
      displayName: json['display_name'] as String? ?? '',
      pairId: json['pair_id'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'display_name': displayName,
      'pair_id': pairId,
    };
  }

  factory UserProfileModel.fromEntity(UserProfile profile) {
    return UserProfileModel(
      id: profile.id,
      email: profile.email,
      displayName: profile.displayName,
      pairId: profile.pairId,
      localImagePath: profile.localImagePath,
    );
  }
}
