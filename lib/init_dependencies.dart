import 'package:blog_app_flutter/core/common/bloc/app_user/app_user_bloc.dart'; // was AppUserCubit
import 'package:blog_app_flutter/core/network/internet_connection.dart';
import 'package:blog_app_flutter/core/secrets/app_secrets.dart';
import 'package:blog_app_flutter/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:blog_app_flutter/features/auth/data/repository/auth_repository_impl.dart';
import 'package:blog_app_flutter/features/auth/domain/repository/auth_repository.dart';
import 'package:blog_app_flutter/features/auth/domain/usecases/current_user.dart';
import 'package:blog_app_flutter/features/auth/domain/usecases/user_login.dart';
import 'package:blog_app_flutter/features/auth/domain/usecases/user_logout.dart';
import 'package:blog_app_flutter/features/auth/domain/usecases/user_signup.dart';
import 'package:blog_app_flutter/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:blog_app_flutter/features/blog/data/datasources/blog_remote_data_source.dart';
import 'package:blog_app_flutter/features/blog/data/repository/blog_repository_impl.dart';
import 'package:blog_app_flutter/features/blog/domain/entity/get_all_blogs.dart';
import 'package:blog_app_flutter/features/blog/domain/repository/blog_repository.dart';
import 'package:blog_app_flutter/features/blog/domain/usecases/upload_blog.dart';
import 'package:blog_app_flutter/features/blog/presentation/bloc/blog_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final servicesLocator = GetIt.instance;

Future<void> initDependencies() async {
  _initAuth();
  _initBlog();
  final supabase = await Supabase.initialize(
    url: AppSecrets.url,
    anonKey: AppSecrets.anonKey,
  );

  servicesLocator.registerLazySingleton(() => supabase.client);
  servicesLocator.registerLazySingleton(() => AppUserBloc()); // was AppUserCubit
  servicesLocator.registerFactory(() => InternetConnection());
  // core
  servicesLocator.registerFactory<ConnectionChecker>(
    () => ConnectionCheckerImpl(servicesLocator()),
  );
}

void _initAuth() {
  // Data sources
  servicesLocator
    ..registerFactory<AuthRemoteDataSource>(
      () => AuthRemoteDataSourceImpl(servicesLocator()),
    )
    // Repository
    ..registerFactory<AuthRepository>(
      () => AuthRepositoryImpl(
        authRemoteDataSource: servicesLocator(),
        connectionChecker: servicesLocator(),
      ),
    )
    // Use cases
    ..registerFactory(() => UserSignUp(authRepository: servicesLocator()))
    ..registerFactory(() => UserLogin(authRepository: servicesLocator()))
    ..registerFactory(() => CurrentUser(servicesLocator()))
    ..registerFactory(() => UserLogout(authRepository: servicesLocator()))
    // Bloc
    ..registerFactory(
      () => AuthBloc(
        userSignUp: servicesLocator(),
        userLogin: servicesLocator(),
        currentUser: servicesLocator(),
        userLogout: servicesLocator(),
        appUserBloc: servicesLocator(), // was appUserCubit
      ),
    );
}

void _initBlog() {
  // Data sources
  servicesLocator
    ..registerFactory<BlogRemoteDataSource>(
      () => BlogRemoteDataSourceImpl(supabaseClient: servicesLocator()),
    )
    // Repository
    ..registerFactory<BlogRepository>(
      () => BlogRepositoryImpl(
        blogRemoteDataSource: servicesLocator(),
        connectionChecker: servicesLocator(),
      ),
    )
    // Use cases
    ..registerFactory(() => UploadBlog(blogRepository: servicesLocator()))
    ..registerFactory(() => GetAllBlogs(blogRepository: servicesLocator()))
    // Bloc
    ..registerLazySingleton(
      () => BlogBloc(
        uploadBlog: servicesLocator(),
        getAllBlogs: servicesLocator(),
      ),
    );
}
