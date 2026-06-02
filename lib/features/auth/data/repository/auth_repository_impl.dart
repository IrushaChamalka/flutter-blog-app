import 'package:blog_app_flutter/core/error/failures.dart';
import 'package:blog_app_flutter/core/network/internet_connection.dart';
import 'package:blog_app_flutter/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:blog_app_flutter/core/common/entity/user.dart';
import 'package:blog_app_flutter/features/auth/data/model/user_model.dart';
import 'package:blog_app_flutter/features/auth/domain/repository/auth_repository.dart';
import 'package:fpdart/fpdart.dart';
import 'package:blog_app_flutter/core/error/exceptions.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource authRemoteDataSource;
  final ConnectionChecker connectionChecker;
  AuthRepositoryImpl({
    required this.authRemoteDataSource, required this.connectionChecker,
  }); //check this constructor

  @override
  Future<Either<Failures, User>> currentUser() async{
    try{

      if (!await (connectionChecker.isConnected)) {
        final session = authRemoteDataSource.currentUserSession;

        if (session == null) {
          return left(Failures('User not logged in!'));
        }

        return right(
          UserModel(
            id: session.user.id,
            email: session.user.email ?? '',
            name: '',
          ),
        );
      }

      final user = await authRemoteDataSource.getCurrentUserData();
      if(user == null) {
        return Left(Failures('No user logged in'));
      }
      return Right(user);
    }on ServerExceptions catch(e) {
      return Left(Failures(e.message));
    }
  }

  @override
  Future<Either<Failures, User>> loginWithEmailAndPassword({
    required String email,
    required String password,
  }) {
    return _getUser(
      () async => await authRemoteDataSource.loginWithEmailAndPassword(
        email: email,
        password: password,
      ),
    );
  }

  @override
  Future<Either<Failures, User>> signUpWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
  }) {
    return _getUser(
      () async => await authRemoteDataSource.signUpWithEmailAndPassword(
        name: name,
        email: email,
        password: password,
      ),
    );
  }

  @override
  Future<Either<Failures, void>> signOut() async {
    try {
      await authRemoteDataSource.signOut();
      return right(null);
    } on ServerExceptions catch (e) {
      return left(Failures(e.message));
    }
  }

  Future<Either<Failures, User>> _getUser(Future<User> Function() fn) async {
    try {

      if(!await (connectionChecker.isConnected)){
        return left(Failures('No internet Connection'));
      }
      final user = await fn();
      return Right(user);
    } on ServerExceptions catch (e) {
      return Left(Failures(e.message));
    }
  }
  
  
}
