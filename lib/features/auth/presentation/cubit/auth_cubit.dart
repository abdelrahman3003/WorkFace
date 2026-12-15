import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/api_error_parser.dart';
import '../../data/repositories/auth_repository.dart';

enum AuthStatus { idle, loading, success, failure }

class AuthState {
  const AuthState({this.status = AuthStatus.idle, this.message, this.isAuthenticated = false});

  final AuthStatus status;
  final String? message;
  final bool isAuthenticated;
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repository) : super(const AuthState());

  final AuthRepository _repository;

  Future<void> restoreSession() async {
    final valid = await _repository.hasValidSession();
    emit(AuthState(status: valid ? AuthStatus.success : AuthStatus.idle, isAuthenticated: valid));
  }

  Future<void> login({
    required String username,
    required String password,
    required String deviceId,
  }) async {
    emit(const AuthState(status: AuthStatus.loading));
    try {
      if (username.trim().isEmpty || password.isEmpty) {
        throw const FormatException(AppStrings.usernamePasswordRequired);
      }
      await _repository.login(username: username, password: password, deviceId: deviceId);
      emit(const AuthState(status: AuthStatus.success, isAuthenticated: true));
    } catch (error) {
      emit(AuthState(
        status: AuthStatus.failure,
        message: parseApiError(error, fallback: AppStrings.loginFailed),
      ));
    }
  }

}
