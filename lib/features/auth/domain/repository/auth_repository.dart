import 'package:blog_app_flutter/core/error/failures.dart';
import 'package:blog_app_flutter/core/common/entity/user.dart';
import 'package:fpdart/fpdart.dart';


//Future for async operations
//Either for error handling

abstract interface class AuthRepository {
  Future<Either<Failures, User>> signUpWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
  });
  
  Future<Either<Failures, User>> loginWithEmailAndPassword({
    required String email,
    required String password,
  });

  Future<Either<Failures, User>> currentUser();

  Future<Either<Failures, void>> signOut();
}