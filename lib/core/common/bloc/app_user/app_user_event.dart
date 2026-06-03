part of 'app_user_bloc.dart';

@immutable
sealed class AppUserEvent extends Equatable {
  const AppUserEvent();

  @override
  List<Object?> get props => [];
}

// Pass a user to mark logged in; pass null to mark logged out.
final class AppUserUpdate extends AppUserEvent {
  final User? user;
  const AppUserUpdate(this.user);
}
