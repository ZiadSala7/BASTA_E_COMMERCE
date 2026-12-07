import '../entities/user_entity.dart';
import '../entities/profile_update_result.dart';

abstract class AuthRepository {
  Future<UserEntity> login(
    String email,
    String password, {
    bool rememberSession = true,
  });
  Future<UserEntity> loginWithGoogle({bool rememberSession = true});
  Future<UserEntity> register(
    String email,
    String password,
    String name,
    String phone,
    String role, {
    String? couponCode,
    String? referralCode,
  });
  Future<String> confirmEmail({required String email, required String token});
  Future<String> resendConfirmation(String email);
  Future<String> forgotPassword(String email);
  Future<String> resetPassword({
    required String email,
    required String token,
    required String newPassword,
  });
  Future<String> changePassword(String oldPassword, String newPassword);
  Future<ProfileUpdateResult> updateProfile({
    String? name,
    String? phone,
    String? email,
    String? currentPassword,
  });
  Future<UserEntity> getCurrentUser();
  Future<void> logout();
  Future<void> deleteAccount({String? currentPassword});
}
