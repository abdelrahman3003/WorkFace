import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:kiosk_attendance/features/auth/data/data_sources/token_storage.dart';

import '../models/employee.dart';

class EmployeeApiDataSource {
  EmployeeApiDataSource({required Dio dio, required TokenStorage tokenStorage})
      : _dio = dio,
        _tokenStorage = tokenStorage;

  final Dio _dio;
  final TokenStorage _tokenStorage;

  Future<List<Employee>> fetchEmployees() async {
    final token = await _tokenStorage.read();
    final response = await _dio.get(
      'https://api.bsmarthr.com/gw/Personnel/Employees',
      queryParameters: {'pageNumber': 1, 'pageSize': 500},
      options: Options(headers: {
        'language-code': 'ar',
        'Authorization': 'Bearer $token',
      }),
    );
    debugPrint('Employee API response status: ${response.statusCode}');
    debugPrint('Employee API response body: ${response.data}');
    final body = response.data;
    final items = body is List
        ? body
        : body is Map<String, dynamic>
            ? (body['items'] ?? body['data'] ?? body['result'] ?? [])
            : <dynamic>[];
    final normalizedItems = items is Map<String, dynamic>
        ? (items['items'] ?? items['data'] ?? [])
        : items;
    return (normalizedItems as List)
        .map((item) => Employee.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}
