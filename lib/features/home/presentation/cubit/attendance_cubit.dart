import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/services/dio_client.dart';
import '../../../../core/services/face_id_service.dart';
import '../../../../core/utils/api_error_parser.dart';
import '../../../auth/data/data_sources/token_storage.dart';
import '../../data/data_sources/employee_api_data_source.dart';
import '../../data/data_sources/employee_cache.dart';
import '../../data/data_sources/local_attendance_data_source.dart';
import '../../data/data_sources/local_face_data_source.dart';

enum AttendanceStatus { loading, ready, submitting, success, error }

class AttendanceState {
  const AttendanceState({
    this.status = AttendanceStatus.loading,
    this.camera,
    this.message,
    this.resultId,
    this.employeeName,
    this.isCheckOut = false,
  });

  final AttendanceStatus status;
  final CameraController? camera;
  final String? message;
  final String? resultId;
  final String? employeeName;
  final bool isCheckOut;
}

class AttendanceCubit extends Cubit<AttendanceState> {
  AttendanceCubit(
    this.cameras, {
    EmployeeApiDataSource? api,
    LocalAttendanceDataSource? localAttendance,
  })  : _api = api ??
            EmployeeApiDataSource(
              dio: DioClient().dio,
              tokenStorage: TokenStorage(),
            ),
        _localAttendance = localAttendance ?? LocalAttendanceDataSource(),
        super(const AttendanceState()) {
    _faceService = FaceIdService();
    initialize();
  }

  final List<CameraDescription> cameras;
  final EmployeeApiDataSource _api;
  final LocalAttendanceDataSource _localAttendance;
  late final FaceIdService _faceService;
  Timer? _timer;
  bool _busy = false;

  Future<void> initialize() async {
    if (cameras.isEmpty) {
      emit(const AttendanceState(status: AttendanceStatus.error));
      return;
    }
    final description = cameras.firstWhere(
      (item) => item.lensDirection == CameraLensDirection.front,
      orElse: () => cameras.first,
    );
    final camera = CameraController(
      description,
      ResolutionPreset.medium,
      enableAudio: false,
    );
    try {
      await camera.initialize();
      await camera.lockCaptureOrientation(DeviceOrientation.portraitUp);
      if (isClosed) {
        await camera.dispose();
        return;
      }
      if (EmployeeCache.instance.employees.isEmpty) {
        await EmployeeCache.instance.loadLocal();
      }
      await _faceService.initialize(await LocalFaceDataSource().readAll());
      emit(AttendanceState(status: AttendanceStatus.ready, camera: camera));
      _startTimer();
    } catch (_) {
      await camera.dispose();
      if (!isClosed) {
        emit(const AttendanceState(status: AttendanceStatus.error));
      }
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => scan());
  }

  void resumeScanning() {
    if (isClosed) return;
    _busy = false;
    emit(AttendanceState(status: AttendanceStatus.ready, camera: state.camera));
    _startTimer();
  }

  Future<void> scan() async {
    final camera = state.camera;
    if (_busy || camera == null || !camera.value.isInitialized) return;
    _busy = true;
    try {
      final matchedId = _faceService.match(
        await _faceService.createFaceId(await camera.takePicture()),
      );
      if (matchedId == null) {
        _timer?.cancel();
        emit(AttendanceState(
          status: AttendanceStatus.error,
          camera: camera,
          message: AppStrings.faceNotRecognized,
        ));
        return;
      }

      final employee = EmployeeCache.instance.findByIdOrCode(matchedId);
      final numericId = int.tryParse(employee?.id ?? matchedId);
      if (numericId == null) {
        _timer?.cancel();
        emit(AttendanceState(
          status: AttendanceStatus.error,
          camera: camera,
          message: AppStrings.invalidEmployeeId,
        ));
        return;
      }

      final now = DateTime.now();
      if (now.hour < 8) {
        _timer?.cancel();
        emit(AttendanceState(
          status: AttendanceStatus.error,
          camera: camera,
          message: AppStrings.outsideAttendanceHours,
        ));
        return;
      }

      final isCheckOut = now.hour >= 16;
      if (isCheckOut && (employee?.uid == null || employee!.uid!.isEmpty)) {
        _timer?.cancel();
        emit(AttendanceState(
          status: AttendanceStatus.error,
          camera: camera,
          message: AppStrings.missingEmployeeUid,
        ));
        return;
      }

      _timer?.cancel();
      emit(AttendanceState(
        status: AttendanceStatus.submitting,
        camera: camera,
        resultId: employee?.code ?? employee?.id ?? matchedId,
        employeeName: employee?.name,
        isCheckOut: isCheckOut,
      ));

      if (isCheckOut) {
        await _api.checkOut(
          employeeId: numericId,
          employeeUid: employee!.uid!,
          timestamp: now,
        );
      } else {
        await _api.checkIn(
          employeeId: numericId,
          timestamp: now,
        );
      }

      await _localAttendance.save(
        employeeId: employee?.id ?? '$numericId',
        action: isCheckOut ? 'check_out' : 'check_in',
      );

      emit(AttendanceState(
        status: AttendanceStatus.success,
        camera: camera,
        resultId: employee?.code ?? employee?.id ?? matchedId,
        employeeName: employee?.name,
        isCheckOut: isCheckOut,
        message:
            isCheckOut ? AppStrings.checkOutSuccess : AppStrings.checkInSuccess,
      ));
    } catch (error) {
      _timer?.cancel();
      emit(AttendanceState(
        status: AttendanceStatus.error,
        camera: camera,
        message: parseApiError(error, fallback: AppStrings.failed),
      ));
    } finally {
      _busy = false;
    }
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    await _faceService.dispose();
    await state.camera?.dispose();
    return super.close();
  }
}
