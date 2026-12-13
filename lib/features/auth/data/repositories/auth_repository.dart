import '../data_sources/auth_api_data_source.dart';
class AuthRepository {
  AuthRepository({required this.api});

  final AuthApiDataSource api;

  Future<void> login({
    required String username,
    required String password,
    required String deviceId,
  }) => api.login(username: username, password: password, deviceId: deviceId);

  Future<bool> hasValidSession() => api.hasValidSession();

}
