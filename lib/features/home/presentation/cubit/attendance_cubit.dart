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
import '../../data/repositories/attendance_repository.dart';

enum AttendanceStatus {
  loading,
  ready,
  scanning,
  recognized,
  submitting,
  success,
  error,
}

class AttendanceState {
  const AttendanceState({
    this.status = AttendanceStatus.loading,
    this.camera,
    this.message,
    this.resultId,
    this.employeeName,
    this.entryType,
    this.isIgnored = false,
    this.isOfflineSaved = false,
    this.timestamp,
    this.scanFeedback,
    this.scanMatched,
  });

  final AttendanceStatus status;
  final CameraController? camera;
  final String? message;
  final String? resultId;
  final String? employeeName;
  final int? entryType;
  final bool isIgnored;
  final bool isOfflineSaved;
  final DateTime? timestamp;
  final String? scanFeedback;
  final bool? scanMatched;

  bool get isCheckOut => !isIgnored && entryType == 2;
}

class AttendanceCubit extends Cubit<AttendanceState> {
  AttendanceCubit(
    this.cameras, {
    this.isCheckOut = false,
    AttendanceRepository? repository,
  }) : super(const AttendanceState()) {
    final api = EmployeeApiDataSource(
      dio: DioClient().dio,
      tokenStorage: TokenStorage(),
    );
    _repository = repository ??
        AttendanceRepository(
          api: api,
          local: LocalAttendanceDataSource(),
        );
    _faceService = FaceIdService();
    initialize();
  }

  final List<CameraDescription> cameras;
  final bool isCheckOut;
  late final AttendanceRepository _repository;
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
      _repository.syncPendingPunches();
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
      emit(AttendanceState(
        status: AttendanceStatus.scanning,
        camera: camera,
        scanFeedback: AppStrings.scanningFace,
      ));

      final List<double> embedding;
      try {
        embedding = await _faceService.createFaceId(await camera.takePicture());
      } on StateError catch (e) {
        if (!isClosed) {
          emit(AttendanceState(
            status: AttendanceStatus.ready,
            camera: camera,
            scanFeedback: e.message,
            scanMatched: false,
          ));
        }
        return;
      }

      final matchedId = _faceService.match(embedding);
      if (matchedId == null) {
        if (!isClosed) {
          emit(AttendanceState(
            status: AttendanceStatus.ready,
            camera: camera,
            scanFeedback: AppStrings.faceNotRecognized,
            scanMatched: false,
          ));
        }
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

      _timer?.cancel();
      emit(AttendanceState(
        status: AttendanceStatus.recognized,
        camera: camera,
        resultId: employee?.code ?? employee?.id ?? matchedId,
        employeeName: employee?.name,
        scanFeedback: AppStrings.faceRecognized,
        scanMatched: true,
      ));

      await Future<void>.delayed(const Duration(milliseconds: 600));
      if (isClosed) return;

      emit(AttendanceState(
        status: AttendanceStatus.submitting,
        camera: camera,
        resultId: employee?.code ?? employee?.id ?? matchedId,
        employeeName: employee?.name,
      ));

      final now = DateTime.now();
      final result = isCheckOut
          ? await _repository.submitSignOut(
              employeeId: numericId,
              timestamp: now,
            )
          : await _repository.submitSignIn(
              employeeId: numericId,
              timestamp: now,
            );

      if (result.isOfflineSaved) {
        emit(AttendanceState(
          status: AttendanceStatus.success,
          camera: camera,
          resultId: employee?.code ?? employee?.id ?? matchedId,
          employeeName: employee?.name,
          isOfflineSaved: true,
          timestamp: result.timestamp,
          message: AppStrings.offlineSavedMessage,
        ));
        return;
      }

      final response = result.response;
      emit(AttendanceState(
        status: AttendanceStatus.success,
        camera: camera,
        resultId: employee?.code ?? employee?.id ?? matchedId,
        employeeName: employee?.name,
        entryType: isCheckOut ? 2 : 1,
        isIgnored: false,
        timestamp: response?.time ?? result.timestamp,
        message: response?.message ??
            (isCheckOut ? AppStrings.checkOutSuccess : AppStrings.checkInSuccess),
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
