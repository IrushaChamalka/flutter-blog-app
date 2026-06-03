part of 'app_user_bloc.dart';

@immutable
sealed class AppUserEvent {}

// Pass a user to mark logged in; pass null to mark logged out.
final class AppUserUpdate extends AppUserEvent {
  final User? user;
  AppUserUpdate(this.user);
}
