import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:kiosk_attendance/features/auth/data/data_sources/token_storage.dart';

import '../../models/employee_face.dart';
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

  Future<String> registerFingerprint({
    required int employeeId,
    required String fingerprintTemplate,
  }) async {
    final token = await _tokenStorage.read();
    final response = await _dio.post(
      'https://api.bsmarthr.com/gw/Attendance/EmployeeFingerprints',
      options: Options(headers: {
        'Content-Type': 'application/json',
        'language-code': 'ar',
        'Authorization': 'Bearer $token',
      }),
      data: {
        'employeeId': employeeId,
        'template': fingerprintTemplate,
      },
    );
    final data = response.data;
    if (data is Map<String, dynamic> && data['uid'] != null) {
      return '${data['uid']}';
    }
    return '';
  }

  Future<List<EmployeeFace>> fetchFingerprints({int? employeeId}) async {
    final token = await _tokenStorage.read();
    final response = await _dio.get(
      'https://api.bsmarthr.com/gw/Attendance/EmployeeFingerprints',
      queryParameters: employeeId != null ? {'employeeId': employeeId} : null,
      options: Options(headers: {
        'language-code': 'ar',
        'Authorization': 'Bearer $token',
      }),
    );
    final body = response.data;
    final items = body is List
        ? body
        : body is Map<String, dynamic>
            ? (body['items'] ?? body['data'] ?? body['result'] ?? [])
            : <dynamic>[];
    final normalizedItems = items is Map<String, dynamic>
        ? (items['items'] ?? items['data'] ?? [])
        : items;

    final faces = <EmployeeFace>[];
    for (final raw in (normalizedItems as List)) {
      if (raw is! Map<String, dynamic>) continue;
      final empId = raw['employeeId']?.toString();
      final template = raw['template']?.toString();
      if (empId == null || template == null || template.isEmpty) continue;
      final embedding = _parseTemplate(template);
      if (embedding == null) continue;
      faces.add(EmployeeFace(
        employeeId: empId,
        employeeUid: raw['employeeUID']?.toString() ?? raw['employeeUid']?.toString(),
        fingerprintUid: raw['uid']?.toString(),
        faceId: embedding,
      ));
    }
    return faces;
  }

  Future<void> checkIn({
    required int employeeId,
    required DateTime timestamp,
  }) async {
    final token = await _tokenStorage.read();
    final dayDate =
        '${timestamp.year}-${timestamp.month.toString().padLeft(2, '0')}-${timestamp.day.toString().padLeft(2, '0')}';
    final inTime =
        '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}:${timestamp.second.toString().padLeft(2, '0')}';

    await _dio.post(
      'https://api.bsmarthr.com/gw/Attendance/AttendanceEntries',
      options: Options(headers: {
        'Content-Type': 'application/json',
        'language-code': 'ar',
        'Authorization': 'Bearer $token',
      }),
      data: {
        'employeeId': employeeId,
        'dayDate': dayDate,
        'attendanceEntries': [
          {
            'id': 0,
            'inDate': dayDate,
            'approvedInTime': inTime,
            'inEntrySource': 1,
            'outEntrySource': 1,
          }
        ],
      },
    );
  }

  List<double>? _parseTemplate(String template) {
    try {
      final decoded = jsonDecode(template);
      if (decoded is! List || decoded.isEmpty) return null;
      return decoded.map((item) => (item as num).toDouble()).toList();
    } catch (_) {
      return null;
    }
  }
}
