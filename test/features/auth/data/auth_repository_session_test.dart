import 'package:busta/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:busta/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:busta/features/auth/data/datasources/firebase_social_auth_datasource.dart';
import 'package:busta/features/auth/data/models/user_model.dart';
import 'package:busta/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryLocal implements AuthLocalDataSource {
  _MemoryLocal(this.token);

  String? token;
  UserModel? user;

  @override
  Future<String?> getToken() async => token;

  @override
  Future<UserModel?> getUser() async => user;

  @override
  Future<void> saveUser(UserModel user, {bool persist = true}) async =>
      this.user = user;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('_MemoryLocal.${invocation.memberName}');
}

class _Remote implements AuthRemoteDataSource {
  int currentUserCalls = 0;

  @override
  Future<UserModel> getCurrentUser() async {
    currentUserCalls++;
    throw Exception('Unauthorized');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('_Remote.${invocation.memberName}');
}

class _Social implements FirebaseSocialAuthDataSource {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('_Social.${invocation.memberName}');
}

void main() {
  test(
    'a leftover "mock_google_session" token is not a signed-in user',
    () async {
      final remote = _Remote();
      final repository = AuthRepositoryImpl(
        remoteDataSource: remote,
        localDataSource: _MemoryLocal('mock_google_session'),
        firebaseSocialAuthDataSource: _Social(),
      );

      // The token goes to the server like any other; with no cached user and
      // no JWT payload there is no session, instead of a fake "Google User".
      await expectLater(repository.getCurrentUser(), throwsException);
      expect(remote.currentUserCalls, 1);
    },
  );
}
