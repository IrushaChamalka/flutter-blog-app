import 'package:blog_app_flutter/core/error/failures.dart';
import 'package:blog_app_flutter/core/usecase/usecase.dart';
import 'package:blog_app_flutter/core/common/entity/user.dart';
import 'package:blog_app_flutter/features/auth/domain/repository/auth_repository.dart';
import 'package:fpdart/fpdart.dart';

class CurrentUser implements UseCase<User, NoParams> {
  final AuthRepository authRepository;

  CurrentUser(this.authRepository);

  @override
  Future<Either<Failures, User>> call(NoParams params) async {
    return await authRepository.currentUser();
  }
}