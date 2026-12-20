import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../data_sources/employee_api_data_source.dart';
import '../data_sources/local_attendance_data_source.dart';
import '../models/attendance_report.dart';
import '../models/pending_punch.dart';
import '../models/punch_response.dart';

class PunchSubmissionResult {
  const PunchSubmissionResult({
    this.response,
    required this.isOfflineSaved,
    required this.timestamp,
  });

  final PunchResponse? response;
  final bool isOfflineSaved;
  final DateTime timestamp;
}

class AttendanceRepository {
  AttendanceRepository({
    required EmployeeApiDataSource api,
    LocalAttendanceDataSource? local,
  })  : _api = api,
        _local = local ?? LocalAttendanceDataSource();

  final EmployeeApiDataSource _api;
  final LocalAttendanceDataSource _local;

  static Future<void>? _activeSync;

  Future<AttendanceReport> getAttendanceReport({
    required int employeeId,
    required DateTime fromDate,
    required DateTime toDate,
  }) =>
      _api.fetchAttendanceReport(
        employeeId: employeeId,
        fromDate: fromDate,
        toDate: toDate,
      );

  Future<PunchSubmissionResult> submitSignIn({
    required int employeeId,
    required DateTime timestamp,
  }) =>
      _submitAction(
        employeeId: employeeId,
        timestamp: timestamp,
        action: 'sign_in',
      );

  Future<PunchSubmissionResult> submitSignOut({
    required int employeeId,
    required DateTime timestamp,
  }) =>
      _submitAction(
        employeeId: employeeId,
        timestamp: timestamp,
        action: 'sign_out',
      );

  Future<PunchSubmissionResult> submitPunch({
    required int employeeId,
    required DateTime timestamp,
  }) =>
      _submitAction(
        employeeId: employeeId,
        timestamp: timestamp,
        action: 'punch',
      );

  Future<PunchSubmissionResult> _submitAction({
    required int employeeId,
    required DateTime timestamp,
    required String action,
  }) async {
    await syncPendingPunches();

    final remaining = await _local.getPendingPunches();
    if (remaining.isNotEmpty) {
      await _enqueueOffline(
        employeeId: employeeId,
        timestamp: timestamp,
        action: action,
      );
      return PunchSubmissionResult(
        isOfflineSaved: true,
        timestamp: timestamp,
      );
    }

    try {
      final response = await _sendToServer(
        employeeId: employeeId,
        timestamp: timestamp,
        action: action,
      );
      await _local.save(
        employeeId: '$employeeId',
        action: _resolvedLocalAction(action, response),
      );
      return PunchSubmissionResult(
        response: response,
        isOfflineSaved: false,
        timestamp: timestamp,
      );
    } on DioException catch (error) {
      if (_isNetworkError(error)) {
        await _enqueueOffline(
          employeeId: employeeId,
          timestamp: timestamp,
          action: action,
        );
        return PunchSubmissionResult(
          isOfflineSaved: true,
          timestamp: timestamp,
        );
      }
      rethrow;
    }
  }

  Future<PunchResponse> _sendToServer({
    required int employeeId,
    required DateTime timestamp,
    required String action,
  }) {
    switch (action) {
      case 'sign_out':
        return _api.signOut(employeeId: employeeId, time: timestamp);
      case 'punch':
        return _api.punch(employeeId: employeeId, time: timestamp);
      case 'sign_in':
      default:
        return _api.signIn(employeeId: employeeId, time: timestamp);
    }
  }

  String _resolvedLocalAction(String action, PunchResponse response) {
    if (action == 'sign_out') return 'check_out';
    if (action == 'sign_in') return 'check_in';
    return response.isCheckOut ? 'check_out' : 'check_in';
  }

  Future<void> syncPendingPunches() {
    if (_activeSync != null) return _activeSync!;
    final future = _runSync().whenComplete(() => _activeSync = null);
    _activeSync = future;
    return future;
  }

  Future<void> _runSync() async {
    final pending = await _local.getPendingPunches();
    if (pending.isEmpty) return;

    for (final item in pending) {
      try {
        final response = await _sendToServer(
          employeeId: item.employeeId,
          timestamp: item.timestamp,
          action: item.action,
        );
        await _local.markPendingPunchProcessed(item.id);
        await _local.save(
          employeeId: '${item.employeeId}',
          action: _resolvedLocalAction(item.action, response),
        );
        debugPrint(
          'AttendanceRepository: Synced offline ${item.action} ${item.id} for employee ${item.employeeId}',
        );
      } on DioException catch (error) {
        if (_isNetworkError(error)) {
          debugPrint('AttendanceRepository: Offline during sync, pausing.');
          break;
        }
        final statusCode = error.response?.statusCode;
        if (statusCode == 460 ||
            statusCode == 400 ||
            statusCode == 404 ||
            statusCode == 422) {
          await _local.markPendingPunchProcessed(item.id);
          debugPrint(
            'AttendanceRepository: Dropped rejected offline ${item.action} ${item.id} (status $statusCode)',
          );
          continue;
        }
        debugPrint('AttendanceRepository: Sync error for ${item.id}: $error');
        break;
      } catch (error) {
        debugPrint('AttendanceRepository: Unexpected sync error: $error');
        break;
      }
    }
  }

  Future<void> _enqueueOffline({
    required int employeeId,
    required DateTime timestamp,
    required String action,
  }) async {
    final pending = PendingPunch(
      id: '${timestamp.microsecondsSinceEpoch}_$employeeId',
      employeeId: employeeId,
      timestamp: timestamp,
      action: action,
    );
    await _local.enqueuePendingPunch(pending);
  }

  bool _isNetworkError(DioException error) {
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.connectionError) {
      return true;
    }
    return error.error is SocketException;
  }
}
