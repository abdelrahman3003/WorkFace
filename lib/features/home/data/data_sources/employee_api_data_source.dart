import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:kiosk_attendance/features/auth/data/data_sources/token_storage.dart';

import '../../../../core/constants/app_strings.dart';
import '../../models/employee_face.dart';
import '../models/attendance_report.dart';
import '../models/employee.dart';
import '../models/punch_response.dart';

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
        employeeUid:
            raw['employeeUID']?.toString() ?? raw['employeeUid']?.toString(),
        fingerprintUid: raw['uid']?.toString(),
        faceId: embedding,
      ));
    }
    return faces;
  }

  Future<void> deleteFingerprint(String fingerprintUid) async {
    final token = await _tokenStorage.read();
    await _dio.delete(
      'https://api.bsmarthr.com/gw/Attendance/EmployeeFingerprints/$fingerprintUid',
      options: Options(headers: {
        'language-code': 'ar',
        'Authorization': 'Bearer $token',
      }),
    );
  }

  Future<void> updateFingerprint({
    required String fingerprintUid,
    required int employeeId,
    required String fingerprintTemplate,
  }) async {
    final token = await _tokenStorage.read();
    await _dio.put(
      'https://api.bsmarthr.com/gw/Attendance/EmployeeFingerprints/$fingerprintUid',
      options: Options(headers: {
        'Content-Type': 'application/json',
        'language-code': 'ar',
        'Authorization': 'Bearer $token',
      }),
      data: {
        'uid': fingerprintUid,
        'employeeId': employeeId,
        'template': fingerprintTemplate,
      },
    );
  }

  Future<AttendanceReport> fetchAttendanceReport({
    required int employeeId,
    required DateTime fromDate,
    required DateTime toDate,
  }) async {
    final token = await _tokenStorage.read();
    final response = await _dio.get(
      'https://api.bsmarthr.com/gw/Attendance/FingerprintKiosk/employees/$employeeId/attendance',
      queryParameters: {
        'fromDate': _formatDate(fromDate),
        'toDate': _formatDate(toDate),
      },
      options: Options(headers: {
        'language-code': 'ar',
        'Authorization': 'Bearer $token',
      }),
    );

    final data = response.data;
    if (data is Map<String, dynamic>) {
      return AttendanceReport.fromJson(data);
    }
    return const AttendanceReport(summary: AttendanceSummary(), days: []);
  }

  Future<PunchResponse> signIn({
    required int employeeId,
    required DateTime time,
  }) async {
    final token = await _tokenStorage.read();
    final response = await _dio.post(
      'https://api.bsmarthr.com/gw/Attendance/FingerprintKiosk/sign-in',
      options: Options(headers: {
        'Content-Type': 'application/json',
        'language-code': 'ar',
        'Authorization': 'Bearer $token',
      }),
      data: {
        'employeeId': employeeId,
        'time': '${_formatDate(time)}T${_formatTime(time)}',
      },
    );

    final data = response.data;
    if (data is Map<String, dynamic>) {
      return PunchResponse.fromJson(data);
    }
    return const PunchResponse();
  }

  Future<PunchResponse> signOut({
    required int employeeId,
    required DateTime time,
  }) async {
    final token = await _tokenStorage.read();
    final response = await _dio.post(
      'https://api.bsmarthr.com/gw/Attendance/FingerprintKiosk/sign-out',
      options: Options(headers: {
        'Content-Type': 'application/json',
        'language-code': 'ar',
        'Authorization': 'Bearer $token',
      }),
      data: {
        'employeeId': employeeId,
        'time': '${_formatDate(time)}T${_formatTime(time)}',
      },
    );

    final data = response.data;
    if (data is Map<String, dynamic>) {
      return PunchResponse.fromJson(data);
    }
    return const PunchResponse();
  }

  Future<PunchResponse> punch({
    required int employeeId,
    required DateTime time,
  }) async {
    final token = await _tokenStorage.read();
    final response = await _dio.post(
      'https://api.bsmarthr.com/gw/Attendance/FingerprintKiosk/punch',
      options: Options(headers: {
        'Content-Type': 'application/json',
        'language-code': 'ar',
        'Authorization': 'Bearer $token',
      }),
      data: {
        'employeeId': employeeId,
        'time': time.toIso8601String(),
      },
    );

    final data = response.data;
    if (data is Map<String, dynamic>) {
      return PunchResponse.fromJson(data);
    }
    return const PunchResponse();
  }

  Future<void> checkIn({
    required int employeeId,
    required DateTime timestamp,
  }) async {
    final token = await _tokenStorage.read();
    final dayDate = _formatDate(timestamp);
    final inTime = _formatTime(timestamp);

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

  Future<List<Map<String, dynamic>>> fetchDayEntries({
    required String employeeUid,
    required String dayDate,
  }) async {
    final token = await _tokenStorage.read();
    final response = await _dio.get(
      'https://api.bsmarthr.com/gw/Attendance/employees/$employeeUid/attendance-entries/$dayDate',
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
    return (items as List).whereType<Map<String, dynamic>>().toList();
  }

  Future<void> checkOut({
    required int employeeId,
    required String employeeUid,
    required DateTime timestamp,
  }) async {
    final token = await _tokenStorage.read();
    final dayDate = _formatDate(timestamp);
    final outTime = _formatTime(timestamp);

    final entries = await fetchDayEntries(
      employeeUid: employeeUid,
      dayDate: dayDate,
    );

    Map<String, dynamic>? openEntry;
    for (final entry in entries) {
      final inTime = entry['approvedInTime']?.toString() ?? '';
      final existingOutTime = entry['approvedOutTime']?.toString() ?? '';
      if (inTime.isNotEmpty && existingOutTime.isEmpty) {
        openEntry = entry;
      }
    }

    if (openEntry == null) {
      throw StateError(AppStrings.noOpenCheckInFound);
    }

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
            'id': openEntry['id'],
            'inDate': openEntry['inDate'] ?? dayDate,
            'approvedInTime': openEntry['approvedInTime'],
            'outDate': dayDate,
            'approvedOutTime': outTime,
            'inEntrySource': 1,
            'outEntrySource': 1,
          }
        ],
      },
    );
  }

  String _formatDate(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  String _formatTime(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}:${dt.second.toString().padLeft(2, '0')}';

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
