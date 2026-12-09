import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/api/api_error.dart';
import '../../../../core/utils/app_strings.dart';

import '../../domain/entities/user_entity.dart';
import '../../domain/usecases/change_password_usecase.dart';
import '../../domain/usecases/confirm_email_usecase.dart';
import '../../domain/usecases/delete_account_usecase.dart';
import '../../domain/usecases/forgot_password_usecase.dart';
import '../../domain/usecases/get_current_user_usecase.dart';
import '../../domain/usecases/google_social_login_usecase.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/usecases/register_usecase.dart';
import '../../domain/usecases/resend_confirmation_usecase.dart';
import '../../domain/usecases/reset_password_usecase.dart';
import '../../domain/usecases/update_profile_usecase.dart';

part 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final LoginUseCase _loginUseCase;
  final GoogleSocialLoginUseCase _googleSocialLoginUseCase;
  final RegisterUseCase _registerUseCase;
  final ConfirmEmailUseCase _confirmEmailUseCase;
  final ResendConfirmationUseCase _resendConfirmationUseCase;
  final ForgotPasswordUseCase _forgotPasswordUseCase;
  final ResetPasswordUseCase _resetPasswordUseCase;
  final ChangePasswordUseCase _changePasswordUseCase;
  final UpdateProfileUseCase _updateProfileUseCase;
  final GetCurrentUserUseCase _getCurrentUserUseCase;
  final LogoutUseCase _logoutUseCase;
  final DeleteAccountUseCase _deleteAccountUseCase;

  AuthCubit({
    required LoginUseCase loginUseCase,
    required GoogleSocialLoginUseCase googleSocialLoginUseCase,
    required RegisterUseCase registerUseCase,
    required ConfirmEmailUseCase confirmEmailUseCase,
    required ResendConfirmationUseCase resendConfirmationUseCase,
    required ForgotPasswordUseCase forgotPasswordUseCase,
    required ResetPasswordUseCase resetPasswordUseCase,
    required ChangePasswordUseCase changePasswordUseCase,
    required UpdateProfileUseCase updateProfileUseCase,
    required GetCurrentUserUseCase getCurrentUserUseCase,
    required LogoutUseCase logoutUseCase,
    required DeleteAccountUseCase deleteAccountUseCase,
  }) : _loginUseCase = loginUseCase,
       _googleSocialLoginUseCase = googleSocialLoginUseCase,
       _registerUseCase = registerUseCase,
       _confirmEmailUseCase = confirmEmailUseCase,
       _resendConfirmationUseCase = resendConfirmationUseCase,
       _forgotPasswordUseCase = forgotPasswordUseCase,
       _resetPasswordUseCase = resetPasswordUseCase,
       _changePasswordUseCase = changePasswordUseCase,
       _updateProfileUseCase = updateProfileUseCase,
       _getCurrentUserUseCase = getCurrentUserUseCase,
       _logoutUseCase = logoutUseCase,
       _deleteAccountUseCase = deleteAccountUseCase,
       super(AuthInitial());

  Future<void> login(
    String email,
    String password, {
    bool rememberSession = true,
  }) async {
    emit(AuthLoading());
    try {
      final user = await _loginUseCase(
        email: email,
        password: password,
        rememberSession: rememberSession,
      );
      if (isClosed) return;
      emit(AuthAuthenticated(user));
    } catch (e) {
      if (isClosed) return;
      final message = _mapErrorMessage(e);
      if (_isEmailConfirmationRequired(message)) {
        emit(AuthEmailConfirmationRequired(email: email, message: message));
        return;
      }

      emit(AuthError(message));
    }
  }

  Future<void> loginWithGoogle({bool rememberSession = true}) async {
    emit(AuthLoading());
    try {
      final user = await _googleSocialLoginUseCase(
        rememberSession: rememberSession,
      );
      if (isClosed) return;
      emit(AuthAuthenticated(user));
    } catch (e) {
      if (isClosed) return;
      emit(AuthError(_mapErrorMessage(e)));
    }
  }

  Future<void> register(
    String email,
    String password,
    String name,
    String phone, {
    String role = 'CUSTOMER',
    String? couponCode,
    String? referralCode,
  }) async {
    emit(AuthLoading());
    try {
      final registeredUser = await _registerUseCase(
        email: email,
        password: password,
        name: name,
        phone: phone,
        role: role,
        couponCode: couponCode,
        referralCode: referralCode,
      );

      // The server e-mails the code when it creates the account. Asking for
      // another code here would replace it, so the code in the first e-mail
      // would not work (APP-3); "resend code" stays on the next screen.
      if (isClosed) return;
      emit(
        AuthRegistrationPending(
          registeredUser,
          message: appStrings().registrationCodeSent,
        ),
      );
    } catch (e) {
      if (isClosed) return;
      final message = _mapErrorMessage(e);
      if (_isEmailConfirmationRequired(message)) {
        emit(AuthEmailConfirmationRequired(email: email, message: message));
        return;
      }

      emit(AuthError(message));
    }
  }

  Future<void> confirmEmail({
    required String email,
    required String token,
  }) async {
    emit(AuthLoading());
    try {
      final message = await _confirmEmailUseCase(email: email, token: token);
      if (isClosed) return;
      emit(AuthEmailConfirmed(localizedServerMessage(message)));
    } catch (e) {
      if (isClosed) return;
      emit(AuthError(_mapErrorMessage(e)));
    }
  }

  Future<void> resendConfirmation(String email) async {
    emit(AuthLoading());
    try {
      // Always 200, whether or not the email is registered: the message is
      // deliberately vague and is not proof that the account exists.
      final message = await _resendConfirmationUseCase(email: email);
      if (isClosed) return;
      emit(AuthConfirmationCodeSent(localizedServerMessage(message)));
    } catch (e) {
      if (isClosed) return;
      emit(AuthError(_mapErrorMessage(e)));
    }
  }

  Future<void> forgotPassword(String email) async {
    emit(AuthLoading());
    try {
      // Always 200, whether or not the email is registered.
      final message = await _forgotPasswordUseCase(email: email);
      if (isClosed) return;
      emit(AuthPasswordResetEmailSent(localizedServerMessage(message)));
    } catch (e) {
      if (isClosed) return;
      emit(AuthError(_mapErrorMessage(e)));
    }
  }

  Future<void> resetPassword({
    required String email,
    required String token,
    required String newPassword,
  }) async {
    emit(AuthLoading());
    try {
      final message = await _resetPasswordUseCase(
        email: email,
        token: token,
        newPassword: newPassword,
      );
      if (isClosed) return;
      emit(AuthPasswordReset(localizedServerMessage(message)));
    } catch (e) {
      if (isClosed) return;
      emit(AuthError(_mapErrorMessage(e)));
    }
  }

  Future<void> changePassword(String oldPassword, String newPassword) async {
    emit(AuthLoading());
    try {
      final message = await _changePasswordUseCase(
        oldPassword: oldPassword,
        newPassword: newPassword,
      );
      if (isClosed) return;
      emit(AuthPasswordChanged(localizedServerMessage(message)));
    } catch (e) {
      if (isClosed) return;
      emit(AuthError(_mapErrorMessage(e)));
      // Still signed in: show the profile again behind the error.
      try {
        final user = await _getCurrentUserUseCase();
        if (isClosed) return;
        emit(AuthAuthenticated(user));
      } catch (_) {}
    }
  }

  Future<void> updateProfile({
    String? name,
    String? phone,
    String? email,
    String? currentPassword,
  }) async {
    emit(AuthLoading());
    try {
      final user = await _updateProfileUseCase(
        name: name,
        phone: phone,
        email: email,
        currentPassword: currentPassword,
      );
      if (isClosed) return;
      if (user.emailVerificationRequired) {
        emit(
          AuthProfileEmailVerificationRequired(
            email: user.user.email,
            message: localizedServerMessage(
              user.message ??
                  'Profile updated. Please check your new email to verify the address before logging in again.',
            ),
          ),
        );
        return;
      }

      emit(AuthProfileUpdated(user.user));
    } catch (e) {
      if (isClosed) return;
      emit(AuthError(_mapErrorMessage(e)));
    }
  }

  Future<void> getCurrentUser() async {
    emit(AuthLoading());
    try {
      final user = await _getCurrentUserUseCase();
      if (isClosed) return;
      emit(AuthAuthenticated(user));
    } catch (e) {
      if (isClosed) return;
      emit(AuthUnauthenticated(message: _mapErrorMessage(e)));
    }
  }

  Future<void> logout() async {
    emit(AuthLoading());
    try {
      await _logoutUseCase();
      if (isClosed) return;
      emit(const AuthUnauthenticated());
    } catch (e) {
      if (isClosed) return;
      emit(AuthError(_mapErrorMessage(e)));
    }
  }

  Future<void> deleteAccount({String? currentPassword}) async {
    emit(AuthLoading());
    try {
      await _deleteAccountUseCase(currentPassword: currentPassword);
      if (isClosed) return;
      emit(const AuthUnauthenticated(message: 'ACCOUNT_DELETED'));
    } catch (e) {
      if (isClosed) return;
      // Refused (wrong password, open orders...): the account still exists,
      // so show the error and then the signed-in profile again.
      emit(AuthError(_mapErrorMessage(e)));
      try {
        final user = await _getCurrentUserUseCase();
        if (isClosed) return;
        emit(AuthAuthenticated(user));
      } catch (_) {}
    }
  }

  String _mapErrorMessage(Object error) {
    const exceptionPrefix = 'Exception: ';
    final message = error.toString().trim();
    if (message.startsWith(exceptionPrefix)) {
      return message.substring(exceptionPrefix.length);
    }
    return message;
  }

  bool _isEmailConfirmationRequired(String message) {
    final normalized = message.toLowerCase();
    final mentionsEmail = normalized.contains('email');
    final asksForConfirmation =
        normalized.contains('confirm') ||
        normalized.contains('verify') ||
        normalized.contains('verification');
    final isPendingAccount =
        normalized.contains('pending') || normalized.contains('not active');

    return (mentionsEmail && asksForConfirmation) || isPendingAccount;
  }
}
