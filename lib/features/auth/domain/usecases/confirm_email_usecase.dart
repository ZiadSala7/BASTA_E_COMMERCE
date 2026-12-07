import '../repositories/auth_repository.dart';

class ConfirmEmailUseCase {
  final AuthRepository _repository;

  const ConfirmEmailUseCase(this._repository);

  Future<String> call({required String email, required String token}) {
    return _repository.confirmEmail(email: email, token: token);
  }
}
