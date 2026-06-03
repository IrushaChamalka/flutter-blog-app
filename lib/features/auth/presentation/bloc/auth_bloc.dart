import 'package:blog_app_flutter/core/common/bloc/app_user/app_user_bloc.dart'; // was AppUserCubit
import 'package:blog_app_flutter/core/usecase/usecase.dart';
import 'package:blog_app_flutter/core/common/entity/user.dart';
import 'package:blog_app_flutter/features/auth/domain/usecases/current_user.dart';
import 'package:blog_app_flutter/features/auth/domain/usecases/user_login.dart';
import 'package:blog_app_flutter/features/auth/domain/usecases/user_logout.dart';
import 'package:blog_app_flutter/features/auth/domain/usecases/user_signup.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final UserSignUp _userSignUp;
  final UserLogin _userLogin;
  final CurrentUser _currentUser;
  final UserLogout _userLogout;
  final AppUserBloc _appUserBloc; // was AppUserCubit

  AuthBloc({
    required UserSignUp userSignUp,
    required UserLogin userLogin,
    required CurrentUser currentUser,
    required UserLogout userLogout,
    required AppUserBloc appUserBloc, // was AppUserCubit
  }) : _userSignUp = userSignUp,
       _userLogin = userLogin,
       _currentUser = currentUser,
       _userLogout = userLogout,
       _appUserBloc = appUserBloc,
       super(AuthInitial()) {
    on<AuthEvent>((_, emit) => emit(AuthLoading()));
    on<AuthSignUp>(_onAuthSignUp);
    on<AuthLogin>(_onAuthLogin);
    on<AuthIsCurrentUserLoggedIn>(_onAuthIsCurrentUserLoggedIn);
    on<AuthLogout>(_onAuthLogout);
  }

  void _onAuthIsCurrentUserLoggedIn(
    AuthIsCurrentUserLoggedIn event,
    Emitter<AuthState> emit,
  ) async {
    final res = await _currentUser(NoParams());
    // ignore: avoid_print
    res.fold(
      (l) => emit(AuthFailure(l.message)),
      (r) => _emitAuthSuccess(r, emit),
    );
  }

  void _onAuthSignUp(AuthSignUp event, Emitter<AuthState> emit) async {
    final res = await _userSignUp(
      UserSignupParams(
        name: event.name,
        email: event.email,
        password: event.password,
      ),
    );

    res.fold(
      (failure) => emit(AuthFailure(failure.message)),
      (user) => _emitAuthSuccess(user, emit),
    );
  }

  void _onAuthLogin(AuthLogin event, Emitter<AuthState> emit) async {
    final res = await _userLogin(
      UserLoginParams(email: event.email, password: event.password),
    );

    res.fold(
      (l) => emit(AuthFailure(l.message)),
      (r) => _emitAuthSuccess(r, emit),
    );
  }

  void _onAuthLogout(AuthLogout event, Emitter<AuthState> emit) async {
    final res = await _userLogout(NoParams());

    res.fold((l) => emit(AuthFailure(l.message)), (_) {
      _appUserBloc.add(AppUserUpdate(null)); // was _appUserCubit.updateUser(null)
      emit(AuthInitial());
    });
  }

  void _emitAuthSuccess(User user, Emitter<AuthState> emit) {
    _appUserBloc.add(AppUserUpdate(user)); // was _appUserCubit.updateUser(user)
    emit(AuthSuccess(user));
  }
}
