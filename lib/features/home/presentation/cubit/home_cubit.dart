import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kiosk_attendance/features/auth/data/data_sources/token_storage.dart';

import '../../../../core/services/dio_client.dart';
import '../../data/data_sources/employee_api_data_source.dart';
import '../../data/data_sources/employee_cache.dart';
import '../../data/data_sources/local_face_data_source.dart';
import '../../data/repositories/attendance_repository.dart';

class HomeCubit extends Cubit<void> {
  HomeCubit({
    LocalFaceDataSource? faces,
    AttendanceRepository? attendanceRepository,
  })  : _api = EmployeeApiDataSource(
            dio: DioClient().dio, tokenStorage: TokenStorage()),
        _faces = faces ?? LocalFaceDataSource(),
        super(null) {
    _attendanceRepository =
        attendanceRepository ?? AttendanceRepository(api: _api);
    _syncTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _attendanceRepository.syncPendingPunches(),
    );
  }

  final EmployeeApiDataSource _api;
  final LocalFaceDataSource _faces;
  late final AttendanceRepository _attendanceRepository;
  final employeeCache = EmployeeCache.instance;
  Timer? _syncTimer;

  Future<void> initialize() async {
    await employeeCache.loadLocal();
    await _attendanceRepository.syncPendingPunches();
    await syncEmployees();
  }

  Future<void> syncEmployees() async {
    try {
      final employees = await _api.fetchEmployees();
      await employeeCache.replace(employees);
      debugPrint('HomeCubit: fetched ${employees.length} employees.');
    } catch (error, stackTrace) {
      debugPrint('HomeCubit employee sync failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }

    try {
      final faces = await _api.fetchFingerprints();
      await _faces.replaceAll(faces);
      debugPrint('HomeCubit: synced ${faces.length} face templates.');
    } catch (error, stackTrace) {
      debugPrint('HomeCubit fingerprint sync failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  @override
  Future<void> close() {
    _syncTimer?.cancel();
    return super.close();
  }
}
