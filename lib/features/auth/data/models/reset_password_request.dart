class ResetPasswordRequest {
  /// The account the code was sent to: the server checks the code against
  /// this email only.
  final String email;
  final String token;
  final String newPassword;

  const ResetPasswordRequest({
    required this.email,
    required this.token,
    required this.newPassword,
  });

  Map<String, dynamic> toJson() {
    return {'email': email.trim(), 'token': token, 'newPassword': newPassword};
  }
}
