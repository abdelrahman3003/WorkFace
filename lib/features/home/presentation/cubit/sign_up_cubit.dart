import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kiosk_attendance/features/auth/data/data_sources/token_storage.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/services/dio_client.dart';
import '../../../../core/utils/api_error_parser.dart';
import '../../data/data_sources/employee_api_data_source.dart';
import '../../data/data_sources/employee_cache.dart';
import '../../data/data_sources/local_face_data_source.dart';
import '../../data/models/employee.dart';
import '../../models/employee_face.dart';

enum SignUpStatus { idle, validating, capturing, saving, success, failure }

class SignUpState {
  const SignUpState({this.status = SignUpStatus.idle, this.message});
  final SignUpStatus status;
  final String? message;
}

class SignUpCubit extends Cubit<SignUpState> {
  SignUpCubit({LocalFaceDataSource? faces, EmployeeApiDataSource? api})
      : _faces = faces ?? LocalFaceDataSource(),
        _api = api ??
            EmployeeApiDataSource(
                dio: DioClient().dio, tokenStorage: TokenStorage()),
        super(const SignUpState());

  final LocalFaceDataSource _faces;
  final EmployeeApiDataSource _api;

  Future<List<EmployeeFace>> loadExistingFaces({bool syncRemote = false}) async {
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

  void setCapturing([String? message]) =>
      emit(SignUpState(status: SignUpStatus.capturing, message: message));

  void setFailure(String message) =>
      emit(SignUpState(status: SignUpStatus.failure, message: message));

  Future<String> registerFingerprint(
          {required int employeeId, required String fingerprintTemplate}) =>
      _api.registerFingerprint(
          employeeId: employeeId, fingerprintTemplate: fingerprintTemplate);

  Future<bool> deleteEmployeeFingerprint(String employeeId) async {
    try {
      final localFaces = await _faces.readAll();
      String? fingerprintUid;
      for (final face in localFaces) {
        if (face.employeeId == employeeId) {
          fingerprintUid = face.fingerprintUid;
          break;
        }
      }

      if (fingerprintUid == null || fingerprintUid.isEmpty) {
        final numericId = int.tryParse(employeeId);
        if (numericId != null) {
          final remoteFaces = await _api.fetchFingerprints(employeeId: numericId);
          for (final face in remoteFaces) {
            if (face.employeeId == employeeId &&
                face.fingerprintUid != null &&
                face.fingerprintUid!.isNotEmpty) {
              fingerprintUid = face.fingerprintUid;
              break;
            }
          }
        }
      }

      if (fingerprintUid != null && fingerprintUid.isNotEmpty) {
        await _api.deleteFingerprint(fingerprintUid);
      }

      await _faces.deleteByEmployeeId(employeeId);
      return true;
    } catch (error) {
      emit(SignUpState(
        status: SignUpStatus.failure,
        message: parseApiError(error, fallback: AppStrings.failed),
      ));
      return false;
    }
  }

  Future<List<Employee>> loadEmployees({bool syncRemote = true}) async {
    if (syncRemote) {
      try {
        final remote = await _api.fetchEmployees();
        await EmployeeCache.instance.replace(remote);
        return remote;
      } catch (_) {
        // Offline or network issue: fall back to local cache
      }
    }
    if (EmployeeCache.instance.employees.isEmpty) {
      await EmployeeCache.instance.loadLocal();
    }
    return EmployeeCache.instance.employees;
  }

  Future<Employee?> findEmployee(String employeeId) async {
    emit(const SignUpState(status: SignUpStatus.validating));
    final trimmed = employeeId.trim();
    if (trimmed.isEmpty) {
      emit(SignUpState(
        status: SignUpStatus.failure,
        message: AppStrings.employeeNotFound,
      ));
      return null;
    }

    if (EmployeeCache.instance.employees.isEmpty) {
      await EmployeeCache.instance.loadLocal();
    }
    final employee = EmployeeCache.instance.findByIdOrCode(trimmed);
    if (employee == null) {
      emit(SignUpState(
        status: SignUpStatus.failure,
        message: AppStrings.employeeNotFound,
      ));
      return null;
    }

    emit(const SignUpState(status: SignUpStatus.idle));
    return employee;
  }

  Future<Employee?> validateEmployeeForRegistration(String employeeId) async {
    emit(const SignUpState(status: SignUpStatus.validating));
    final trimmed = employeeId.trim();
    if (trimmed.isEmpty) {
      emit(SignUpState(
        status: SignUpStatus.failure,
        message: AppStrings.employeeNotFound,
      ));
      return null;
    }

    if (EmployeeCache.instance.employees.isEmpty) {
      await EmployeeCache.instance.loadLocal();
    }
    final employee = EmployeeCache.instance.findByIdOrCode(trimmed);
    if (employee == null) {
      emit(SignUpState(
        status: SignUpStatus.failure,
        message: AppStrings.employeeNotFound,
      ));
      return null;
    }

    final existingFaces = await _faces.readAll();
    final alreadyRegistered = existingFaces.any(
      (face) => face.employeeId == employee.id,
    );
    if (alreadyRegistered) {
      emit(SignUpState(
        status: SignUpStatus.failure,
        message: AppStrings.employeeAlreadyHasFaceId,
      ));
      return null;
    }

    emit(const SignUpState(status: SignUpStatus.idle));
    return employee;
  }

  Future<bool> validateEmployee(String employeeId) async {
    emit(const SignUpState(status: SignUpStatus.validating));
    if (!EmployeeCache.instance.contains(employeeId)) {
      await EmployeeCache.instance.loadLocal();
    }
    if (!EmployeeCache.instance.contains(employeeId)) {
      emit(SignUpState(
          status: SignUpStatus.failure, message: AppStrings.employeeNotFound));
      return false;
    }
    emit(const SignUpState(status: SignUpStatus.capturing));
    return true;
  }

  Future<void> saveFace(
      {required String employeeId, required List<double> faceId}) async {
    emit(const SignUpState(status: SignUpStatus.saving));
    try {
      if (!EmployeeCache.instance.contains(employeeId)) {
        await EmployeeCache.instance.loadLocal();
      }
      final employee = EmployeeCache.instance.findByIdOrCode(employeeId);
      final numericId = int.tryParse(employee?.id ?? employeeId.trim());
      if (numericId == null) {
        emit(SignUpState(
          status: SignUpStatus.failure,
          message: AppStrings.invalidEmployeeId,
        ));
        return;
      }

      final template = jsonEncode(faceId);
      final fingerprintUid = await _api.registerFingerprint(
        employeeId: numericId,
        fingerprintTemplate: template,
      );

      await _faces.save(EmployeeFace(
        employeeId: employee?.id ?? '$numericId',
        employeeUid: employee?.uid,
        fingerprintUid: fingerprintUid.isEmpty ? null : fingerprintUid,
        faceId: faceId,
      ));
      emit(const SignUpState(status: SignUpStatus.success));
    } on DioException catch (error) {
      final data = error.response?.data;
      final serverMsg = data is Map<String, dynamic>
          ? (data['message'] ?? data['title'] ?? data['error'])?.toString()
          : null;
      emit(SignUpState(
        status: SignUpStatus.failure,
        message: serverMsg ?? error.message ?? AppStrings.registrationFailed,
      ));
    } catch (error) {
      emit(
          SignUpState(status: SignUpStatus.failure, message: error.toString()));
    }
  }
}
