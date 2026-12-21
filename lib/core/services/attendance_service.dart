import 'dart:async';

import 'package:camera/camera.dart';

import '../../features/home/data/repositories/attendance_repository.dart';
import '../../features/home/data/repositories/employee_repository.dart';
import '../constants/app_strings.dart';
import '../utils/repo_result.dart';
import 'camera_service.dart';
import 'face_id_service.dart';

sealed class AttendanceScanResult {
  const AttendanceScanResult();
}

final class AttendanceScanMatched extends AttendanceScanResult {
  const AttendanceScanMatched({
    required this.employeeId,
    required this.displayId,
    required this.employeeName,
  });

  final int employeeId;
  final String displayId;
  final String employeeName;
}

final class AttendanceScanWarning extends AttendanceScanResult {
  const AttendanceScanWarning(this.message);
  final String message;
}

final class AttendanceScanError extends AttendanceScanResult {
  const AttendanceScanError(this.message);
  final String message;
}

class AttendanceService {
  AttendanceService({
    required CameraService cameraService,
    required FaceIdService faceIdService,
    required EmployeeRepository employeeRepository,
    required AttendanceRepository attendanceRepository,
  })  : _cameraService = cameraService,
        _faceIdService = faceIdService,
        _employeeRepository = employeeRepository,
        _attendanceRepository = attendanceRepository;

  final CameraService _cameraService;
  final FaceIdService _faceIdService;
  final EmployeeRepository _employeeRepository;
  final AttendanceRepository _attendanceRepository;

  CameraController? get cameraController => _cameraService.controller;

  bool get isReady => _cameraService.isInitialized;

  Future<RepoResult<CameraController>> initialize(
    List<CameraDescription> cameras,
  ) async {
    final cameraResult = await _cameraService.initializeFrontCamera(cameras);
    if (!cameraResult.isSuccess || cameraResult.data == null) {
      return RepoResult.failure(
        cameraResult.error ?? AppStrings.cameraUnavailable,
      );
    }

    await _employeeRepository.ensureEmployeesLoaded();
    final faces = await _employeeRepository.getFaces();
    final faceInitResult = await _faceIdService.initSafely(faces);
    if (!faceInitResult.isSuccess) {
      await _cameraService.dispose();
      return RepoResult.failure(
        faceInitResult.error ?? AppStrings.faceInitializationFailed,
      );
    }

    unawaited(_attendanceRepository.syncPendingPunches());
    return RepoResult.success(cameraResult.data);
  }

  Future<AttendanceScanResult> scanAndRecognize() async {
    final photoResult = await _cameraService.takePicture();
    if (!photoResult.isSuccess || photoResult.data == null) {
      return AttendanceScanWarning(
        photoResult.error ?? AppStrings.cameraUnavailable,
      );
    }

    final recognitionResult =
        await _faceIdService.recognizeEmployeeId(photoResult.data!);
    if (!recognitionResult.isSuccess) {
      return AttendanceScanWarning(
        recognitionResult.error ?? AppStrings.noFaceDetected,
      );
    }

    final matchedId = recognitionResult.data;
    if (matchedId == null) {
      return AttendanceScanWarning(AppStrings.faceNotRecognized);
    }

    final employee =
        _employeeRepository.findCachedEmployeeByIdOrCode(matchedId);
    final numericId = int.tryParse(employee?.id ?? matchedId);
    if (numericId == null) {
      return AttendanceScanError(AppStrings.invalidEmployeeId);
    }

    return AttendanceScanMatched(
      employeeId: numericId,
      displayId: employee?.code ?? employee?.id ?? matchedId,
      employeeName: employee?.name ?? '',
    );
  }

  Future<RepoResult<PunchSubmissionResult>> submitAttendance({
    required int employeeId,
    required bool isCheckOut,
  }) {
    return _attendanceRepository.submitAttendance(
      employeeId: employeeId,
      isCheckOut: isCheckOut,
      timestamp: DateTime.now(),
    );
  }

  Future<void> dispose() async {
    await _faceIdService.dispose();
    await _cameraService.dispose();
  }
}
