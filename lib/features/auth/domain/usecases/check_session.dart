import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/auth/domain/entities/user_session.dart';
import 'package:flutter_application_1/features/auth/domain/repositories/auth_repository.dart';

class CheckSession implements UseCase<UserSession?, NoParams> {
  const CheckSession(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<UserSession?>> call(NoParams params) {
    return _repository.checkSession();
  }
}
