import 'package:dio/dio.dart';
import 'package:kiosk_attendance/features/auth/data/data_sources/token_storage.dart';

import '../../../../core/constants/app_strings.dart';

class AuthApiDataSource {
  AuthApiDataSource({required Dio dio, required TokenStorage tokenStorage})
      : _dio = dio,
        _tokenStorage = tokenStorage;

  static const _baseUrl = 'https://api.bsmarthr.com/gw';
  final Dio _dio;
  final TokenStorage _tokenStorage;

  Future<void> login({
    required String username,
    required String password,
    required String deviceId,
  }) async {
    final response = await _dio.post(
      '$_baseUrl/UserManagement/Auth',
      options: Options(headers: {
        'Content-Type': 'application/json',
        'language-code': 'ar',
      }),
      data: {
        'userName': username,
        'password': password,
        'deviceId': deviceId,
        'deviceInfo': 'Face ID kiosk',
      },
    );
    final data = response.data;
    final token =
        data is Map<String, dynamic> ? data['token'] as String? : null;
    if (token == null || token.isEmpty) {
      final backendMsg = data is Map<String, dynamic>
          ? (data['title'] ?? data['message'] ?? data['error'])?.toString()
          : null;
      throw StateError(
        (backendMsg != null && backendMsg.trim().isNotEmpty)
            ? backendMsg.trim()
            : AppStrings.tokenMissing,
      );
    }
    await _tokenStorage.saveSession(
        token: token, username: username, deviceId: deviceId);
  }

  Future<bool> hasValidSession() => _tokenStorage.hasValidSession();
}
