import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/networking/api_error_parser.dart';
import '../../../../core/utils/repo_result.dart';
import '../../models/employee_face.dart';
import '../data_sources/employee_api_data_source.dart';
import '../data_sources/employee_cache.dart';
import '../data_sources/local_face_data_source.dart';
import '../models/employee.dart';

class EmployeeRepository {
  EmployeeRepository({
    required EmployeeApiDataSource api,
    required LocalFaceDataSource faces,
    EmployeeCache? cache,
  })  : _api = api,
        _faces = faces,
        _cache = cache ?? EmployeeCache.instance;

  final EmployeeApiDataSource _api;
  final LocalFaceDataSource _faces;
  final EmployeeCache _cache;

  Future<void> loadLocalEmployees() => _cache.loadLocal();

  Future<void> ensureEmployeesLoaded() async {
    if (_cache.employees.isEmpty) {
      await _cache.loadLocal();
    }
  }

  Employee? findCachedEmployeeByIdOrCode(String idOrCode) =>
      _cache.findByIdOrCode(idOrCode);

  Future<List<Employee>> getEmployees({bool syncRemote = true}) async {
    if (syncRemote) {
      try {
        final remote = await _api.fetchEmployees();
        await _cache.replace(remote);
        return remote;
      } catch (_) {
        // Offline or network issue: fall back to local cache
      }
    }
    await ensureEmployeesLoaded();
    return _cache.employees;
  }

  Future<List<EmployeeFace>> getFaces({bool syncRemote = false}) async {
    if (syncRemote) {
      try {
        final remote = await _api.fetchFingerprints();
        await _faces.replaceAll(remote);
        return remote;
      } catch (_) {
        // Offline or network issue: fall back to local cache
      }
    }
    return _faces.readAll();
  }

  Future<RepoResult<Employee>> findEmployee(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return RepoResult.failure(AppStrings.employeeNotFound);
    }
    await ensureEmployeesLoaded();
    final employee = _cache.findByIdOrCode(trimmed);
    if (employee == null) {
      return RepoResult.failure(AppStrings.employeeNotFound);
    }
    return RepoResult.success(employee);
  }

  Future<RepoResult<void>> registerEmployeeFace({
    required String employeeId,
    required List<double> faceId,
  }) async {
    try {
      if (!_cache.contains(employeeId)) {
        await _cache.loadLocal();
      }
      final employee = _cache.findByIdOrCode(employeeId);
      final numericId = int.tryParse(employee?.id ?? employeeId.trim());
      if (numericId == null) {
        return RepoResult.failure(AppStrings.invalidEmployeeId);
      }

      final fingerprintUid = await _api.registerFingerprint(
        employeeId: numericId,
        fingerprintTemplate: jsonEncode(faceId),
      );

      await _faces.save(EmployeeFace(
        employeeId: employee?.id ?? '$numericId',
        employeeUid: employee?.uid,
        fingerprintUid: fingerprintUid.isEmpty ? null : fingerprintUid,
        faceId: faceId,
      ));
      return const RepoResult.success(null);
    } catch (error) {
      return RepoResult.failure(
        parseApiError(error, fallback: AppStrings.registrationFailed),
      );
    }
  }

  Future<RepoResult<void>> deleteEmployeeFingerprint(String employeeId) async {
    try {
      final localFaces = await _faces.readAll();
      String? fingerprintUid = localFaces
          .where((f) => f.employeeId == employeeId)
          .map((f) => f.fingerprintUid)
          .whereType<String>()
          .firstOrNull;

      if (fingerprintUid == null || fingerprintUid.isEmpty) {
        final numericId = int.tryParse(employeeId);
        if (numericId != null) {
          final remoteFaces =
              await _api.fetchFingerprints(employeeId: numericId);
          fingerprintUid = remoteFaces
              .where((f) => f.employeeId == employeeId)
              .map((f) => f.fingerprintUid)
              .whereType<String>()
              .firstOrNull;
        }
      }

      if (fingerprintUid != null && fingerprintUid.isNotEmpty) {
        await _api.deleteFingerprint(fingerprintUid);
      }
      await _faces.deleteByEmployeeId(employeeId);
      return const RepoResult.success(null);
    } catch (error) {
      return RepoResult.failure(
        parseApiError(error, fallback: AppStrings.failed),
      );
    }
  }

  Future<void> syncEmployeesAndFaces() async {
    try {
      final employees = await _api.fetchEmployees();
      await _cache.replace(employees);
      debugPrint('EmployeeRepository: fetched ${employees.length} employees.');
    } catch (error, stackTrace) {
      debugPrint('EmployeeRepository employee sync failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }

    try {
      final faces = await _api.fetchFingerprints();
      await _faces.replaceAll(faces);
      debugPrint('EmployeeRepository: synced ${faces.length} face templates.');
    } catch (error, stackTrace) {
      debugPrint('EmployeeRepository fingerprint sync failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }
}
