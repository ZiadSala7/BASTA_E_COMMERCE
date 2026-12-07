import 'auth_message_response.dart';

/// `POST /users/change-password`: older tokens stop working, so the
/// response carries a new one for this session in `data.token`.
class ChangePasswordResponse {
  final String message;
  final String? token;

  const ChangePasswordResponse({required this.message, this.token});

  factory ChangePasswordResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    final rawToken = data is Map ? data['token'] : json['token'];
    final token = rawToken is String && rawToken.trim().isNotEmpty
        ? rawToken.trim()
        : null;
    return ChangePasswordResponse(
      message: AuthMessageResponse.fromJson(json).message,
      token: token,
    );
  }
}
