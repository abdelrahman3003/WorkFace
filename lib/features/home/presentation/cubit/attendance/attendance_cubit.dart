import 'dart:async';

import 'package:camera/camera.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/constants/app_strings.dart';
import '../../../../../core/services/attendance_service.dart';
import '../../../data/repositories/attendance_repository.dart';

part 'attendance_state.dart';

class AttendanceCubit extends Cubit<AttendanceState> {
  AttendanceCubit({
    required List<CameraDescription> cameras,
    required AttendanceService attendanceService,
    this.isCheckOut = false,
  })  : _cameras = cameras,
        _attendanceService = attendanceService,
        super(const AttendanceInitial()) {
    initialize();
  }

  final List<CameraDescription> _cameras;
  final bool isCheckOut;
  final AttendanceService _attendanceService;

  Timer? _scanTimer;
  bool _isScanning = false;

  Future<void> initialize() async {
    emit(const AttendanceLoading());

    final result = await _attendanceService.initialize(_cameras);
    if (isClosed) {
      await _attendanceService.dispose();
      return;
    }

    if (!result.isSuccess || result.data == null) {
      final message = result.error ?? AppStrings.cameraUnavailable;
      emit(AttendanceError(message: message, isCameraError: true));
      return;
    }

    _emitReady(result.data!);
    _startAutoScan();
  }

  void resumeScanning() {
    final camera = _attendanceService.cameraController;
    if (isClosed || camera == null) return;

    _isScanning = false;
    _emitReady(camera);
    _startAutoScan();
  }

  void _startAutoScan() {
    _scanTimer?.cancel();
    _scanTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => scan(),
    );
  }

  Future<void> scan() async {
    final camera = _attendanceService.cameraController;
    if (_isScanning || camera == null || !_attendanceService.isReady) return;

    _isScanning = true;
    emit(AttendanceScanning(
      camera: camera,
      feedbackMessage: AppStrings.scanningFace,
    ));

    final scanResult = await _attendanceService.scanAndRecognize();
    if (isClosed) {
      _isScanning = false;
      return;
    }

    await _handleScanResult(camera, scanResult);
  }

  Future<void> _handleScanResult(
    CameraController camera,
    AttendanceScanResult scanResult,
  ) async {
    if (scanResult is AttendanceScanWarning) {
      _isScanning = false;
      _emitReady(
        camera,
        feedbackMessage: scanResult.message,
        hasScanWarning: true,
      );
      return;
    }

    if (scanResult is AttendanceScanError) {
      _isScanning = false;
      _scanTimer?.cancel();
      emit(AttendanceError(message: scanResult.message, isCameraError: false));
      return;
    }

    if (scanResult is AttendanceScanMatched) {
      await _submitAttendance(camera, scanResult);
    }
  }

  Future<void> _submitAttendance(
    CameraController camera,
    AttendanceScanMatched employee,
  ) async {
    _scanTimer?.cancel();

    emit(AttendanceRecognized(
      camera: camera,
      resultId: employee.displayId,
      employeeName: employee.employeeName,
      feedbackMessage: AppStrings.faceRecognized,
    ));

    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (isClosed) {
      _isScanning = false;
      return;
    }

    emit(AttendanceSubmitting(
      camera: camera,
      resultId: employee.displayId,
      employeeName: employee.employeeName,
    ));

    final submitResult = await _attendanceService.submitAttendance(
      employeeId: employee.employeeId,
      isCheckOut: isCheckOut,
    );
    _isScanning = false;
    if (isClosed) return;

    if (!submitResult.isSuccess || submitResult.data == null) {
      final message = submitResult.error ?? AppStrings.failed;
      emit(AttendanceError(message: message, isCameraError: false));
      return;
    }

    _emitSuccess(camera, employee, submitResult.data!);
  }

  void _emitReady(
    CameraController camera, {
    String? feedbackMessage,
    bool hasScanWarning = false,
  }) {
    emit(AttendanceReady(
      camera: camera,
      feedbackMessage: feedbackMessage ?? AppStrings.attendanceScanInstruction,
      hasScanWarning: hasScanWarning,
    ));
  }

  void _emitSuccess(
    CameraController camera,
    AttendanceScanMatched employee,
    PunchSubmissionResult result,
  ) {
    final entryType = isCheckOut ? 2 : 1;

    if (result.isOfflineSaved) {
      emit(AttendanceSuccess(
        camera: camera,
        resultId: employee.displayId,
        employeeName: employee.employeeName,
        entryType: entryType,
        isOfflineSaved: true,
        timestamp: result.timestamp,
        message: AppStrings.offlineSavedMessage,
      ));
      return;
    }

    final defaultMessage =
        isCheckOut ? AppStrings.checkOutSuccess : AppStrings.checkInSuccess;

    emit(AttendanceSuccess(
      camera: camera,
      resultId: employee.displayId,
      employeeName: employee.employeeName,
      entryType: entryType,
      isOfflineSaved: false,
      timestamp: result.response?.time ?? result.timestamp,
      message: result.response?.message ?? defaultMessage,
    ));
  }

  @override
  Future<void> close() async {
    _scanTimer?.cancel();
    await _attendanceService.dispose();
    return super.close();
  }
}
