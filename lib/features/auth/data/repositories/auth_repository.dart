import '../../../../core/constants/app_strings.dart';
import '../../../../core/networking/api_error_parser.dart';
import '../../../../core/utils/repo_result.dart';
import '../data_sources/auth_api_data_source.dart';

class AuthRepository {
  AuthRepository({required this.api});

  final AuthApiDataSource api;

  Future<RepoResult<void>> login({
    required String username,
    required String password,
    required String deviceId,
  }) async {
    try {
      if (username.trim().isEmpty || password.isEmpty) {
        return RepoResult.failure(AppStrings.usernamePasswordRequired);
      }
      await api.login(
        username: username,
        password: password,
        deviceId: deviceId,
      );
      return const RepoResult.success(null);
    } catch (error) {
      return RepoResult.failure(
        parseApiError(error, fallback: AppStrings.loginFailed),
      );
    }
  }

  Future<bool> hasValidSession() => api.hasValidSession();
}
