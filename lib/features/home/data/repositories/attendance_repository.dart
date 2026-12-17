import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../data_sources/employee_api_data_source.dart';
import '../data_sources/local_attendance_data_source.dart';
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

  Future<PunchSubmissionResult> submitPunch({
    required int employeeId,
    required DateTime timestamp,
  }) async {
    await syncPendingPunches();

    final remaining = await _local.getPendingPunches();
    if (remaining.isNotEmpty) {
      await _enqueueOffline(employeeId: employeeId, timestamp: timestamp);
      return PunchSubmissionResult(
        isOfflineSaved: true,
        timestamp: timestamp,
      );
    }

    try {
      final response = await _api.punch(
        employeeId: employeeId,
        time: timestamp,
      );
      await _local.save(
        employeeId: '$employeeId',
        action: response.isCheckOut ? 'check_out' : 'check_in',
      );
      return PunchSubmissionResult(
        response: response,
        isOfflineSaved: false,
        timestamp: timestamp,
      );
    } on DioException catch (error) {
      if (_isNetworkError(error)) {
        await _enqueueOffline(employeeId: employeeId, timestamp: timestamp);
        return PunchSubmissionResult(
          isOfflineSaved: true,
          timestamp: timestamp,
        );
      }
      rethrow;
    }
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
        final response = await _api.punch(
          employeeId: item.employeeId,
          time: item.timestamp,
        );
        await _local.markPendingPunchProcessed(item.id);
        await _local.save(
          employeeId: '${item.employeeId}',
          action: response.isCheckOut ? 'check_out' : 'check_in',
        );
        debugPrint(
          'AttendanceRepository: Synced offline punch ${item.id} for employee ${item.employeeId}',
        );
      } on DioException catch (error) {
        if (_isNetworkError(error)) {
          debugPrint('AttendanceRepository: Offline during sync, pausing.');
          break;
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
  }) async {
    final pending = PendingPunch(
      id: '${timestamp.microsecondsSinceEpoch}_$employeeId',
      employeeId: employeeId,
      timestamp: timestamp,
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
