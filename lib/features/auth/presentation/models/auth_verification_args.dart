enum AuthVerificationFlow { registration, emailConfirmation, passwordReset }

class AuthVerificationArgs {
  final AuthVerificationFlow flow;
  final String destination;
  final String? name;
  final String? email;
  final String? password;
  final String? phone;

  const AuthVerificationArgs.registration({
    required String this.name,
    required String this.email,
    required String this.password,
    this.phone,
  }) : flow = AuthVerificationFlow.registration,
       destination = email;

  const AuthVerificationArgs.emailConfirmation({required String this.email})
    : flow = AuthVerificationFlow.emailConfirmation,
      destination = email,
      name = null,
      password = null,
      phone = null;

  /// [destination] is the email the reset code was sent to.
  const AuthVerificationArgs.passwordReset({required String destination})
    : flow = AuthVerificationFlow.passwordReset,
      destination = destination,
      name = null,
      email = destination,
      password = null,
      phone = null;
}

class AuthPasswordResetArgs {
  final String token;

  /// The account the code was sent to; the server needs it with the code.
  final String email;

  const AuthPasswordResetArgs({this.token = '', this.email = ''});
}
