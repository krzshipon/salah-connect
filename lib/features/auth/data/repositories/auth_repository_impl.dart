import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_data_source.dart';
import '../models/user_profile_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;
  final AuthLocalDataSource localDataSource;

  AuthRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Future<UserProfile> signUp(String email, String password) async {
    final model = await remoteDataSource.signUp(email, password);
    return model;
  }

  @override
  Future<UserProfile> signIn(String email, String password) async {
    final model = await remoteDataSource.signIn(email, password);
    final imagePath = await localDataSource.getLocalImagePath();
    return model.copyWith(localImagePath: imagePath);
  }

  @override
  Future<UserProfile?> getCurrentProfile() async {
    final model = await remoteDataSource.getCurrentProfile();
    if (model == null) return null;
    final imagePath = await localDataSource.getLocalImagePath();
    return model.copyWith(localImagePath: imagePath);
  }

  @override
  Future<UserProfile?> getPartnerProfile(String pairId, String myId) async {
    return remoteDataSource.getPartnerProfile(pairId, myId);
  }

  @override
  Future<void> saveProfile(UserProfile profile) async {
    final model = UserProfileModel.fromEntity(profile);
    await remoteDataSource.saveProfile(model);
    if (profile.localImagePath != null) {
      await localDataSource.saveLocalImagePath(profile.localImagePath!);
    }
  }

  @override
  Future<void> unpair() => remoteDataSource.unpair();

  @override
  Future<void> signOut() => remoteDataSource.signOut();
}
