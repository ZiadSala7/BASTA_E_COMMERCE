part of '../auth_local_datasource.dart';

abstract class AuthLocalDataSource implements SessionTokenStore {
  Future<void> saveUser(UserModel user, {bool persist = true});
  Future<UserModel?> getUser();
  Future<void> clearUser();

  /// Swaps the session token (e.g. after a password change) and keeps the
  /// current choice of remembering the session on this device.
  Future<void> replaceToken(String token);
}
