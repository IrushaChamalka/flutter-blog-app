// Converted from AppUserCubit to AppUserBloc (event-driven).
import 'package:blog_app_flutter/core/common/entity/user.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'app_user_event.dart';
part 'app_user_state.dart';

class AppUserBloc extends Bloc<AppUserEvent, AppUserState> {
  AppUserBloc() : super(AppUserInitial()) {
    on<AppUserUpdate>(_onAppUserUpdate);
  }

  // Same logic as the old updateUser() method, now triggered by an event.
  void _onAppUserUpdate(AppUserUpdate event, Emitter<AppUserState> emit) {
    if (event.user == null) {
      emit(AppUserInitial());
    } else {
      emit(AppUserLoggedIn(event.user!));
    }
  }
}
