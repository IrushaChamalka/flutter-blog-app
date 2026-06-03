part of 'auth_bloc.dart';

@immutable
sealed class AuthEvent extends Equatable{
  const AuthEvent();
  @override
  List<Object?> get props => [];
  
}

final class AuthSignUp extends AuthEvent {
  final String name;
  final String email;
  final String password;

  const AuthSignUp({
    required this.name,
    required this.email,
    required this.password,
  });
  
  
}

final class AuthLogin extends AuthEvent {
  final String email;
  final String password;

  const AuthLogin({
    required this.email,
    required this.password,
  });
}

final class AuthIsCurrentUserLoggedIn extends AuthEvent {}

final class AuthLogout extends AuthEvent {}
