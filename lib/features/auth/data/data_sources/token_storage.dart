import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorage {
  TokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const _tokenKey = 'auth_token';
  static const _usernameKey = 'auth_username';
  static const _deviceIdKey = 'auth_device_id';
  final FlutterSecureStorage _storage;

  Future<void> saveSession(
      {required String token,
      required String username,
      required String deviceId}) async {
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _usernameKey, value: username);
    await _storage.write(key: _deviceIdKey, value: deviceId);
  }

  Future<String?> read() => _storage.read(key: _tokenKey);

  Future<bool> hasValidSession() async {
    final token = await read();
    if (token == null || token.isEmpty) return false;
    try {
      final parts = token.split('.');
      if (parts.length != 3) return true;
      final payload = jsonDecode(
              utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))))
          as Map<String, dynamic>;
      final expiry = (payload['exp'] as num?)?.toInt();
      return expiry == null ||
          DateTime.now()
              .isBefore(DateTime.fromMillisecondsSinceEpoch(expiry * 1000));
    } catch (_) {
      return false;
    }
  }

  Future<void> clear() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _usernameKey);
    await _storage.delete(key: _deviceIdKey);
  }
}
