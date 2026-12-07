class UpdateProfileRequest {
  final String? name;
  final String? phone;
  final String? email;

  /// Required by the server when [email] changes on an account that has a
  /// password (Google-only accounts have none).
  final String? currentPassword;

  const UpdateProfileRequest({
    this.name,
    this.phone,
    this.email,
    this.currentPassword,
  });

  Map<String, dynamic> toJson() {
    return {
      if (name != null && name!.trim().isNotEmpty) 'name': name,
      if (phone != null && phone!.trim().isNotEmpty) 'phone': phone,
      if (email != null && email!.trim().isNotEmpty) 'email': email,
      if (email != null &&
          email!.trim().isNotEmpty &&
          currentPassword != null &&
          currentPassword!.isNotEmpty)
        'currentPassword': currentPassword,
    };
  }
}
