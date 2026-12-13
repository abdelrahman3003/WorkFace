import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';
import '../../../../core/services/face_id_service.dart';
import '../../../../core/constants/app_strings.dart';
import '../../data/data_sources/local_face_data_source.dart';

enum AttendanceStatus { loading, ready, error }

class AttendanceState {
  const AttendanceState({this.status = AttendanceStatus.loading, this.camera, this.message, this.resultId});
  final AttendanceStatus status;
  final CameraController? camera;
  final String? message;
  final String? resultId;
}

class AttendanceCubit extends Cubit<AttendanceState> {
  AttendanceCubit(this.cameras) : super(const AttendanceState()) {
    _faceService = FaceIdService();
    initialize();
  }
  final List<CameraDescription> cameras;
  late final FaceIdService _faceService;
  Timer? _timer;
  bool _busy = false;

  Future<void> initialize() async {
    if (cameras.isEmpty) {
      emit(const AttendanceState(status: AttendanceStatus.error));
      return;
    }
    final description = cameras.firstWhere((item) => item.lensDirection == CameraLensDirection.front, orElse: () => cameras.first);
    final camera = CameraController(description, ResolutionPreset.medium, enableAudio: false);
    try {
      await camera.initialize();
      await camera.lockCaptureOrientation(DeviceOrientation.portraitUp);
      emit(AttendanceState(status: AttendanceStatus.ready, camera: camera));
      await _faceService.initialize(await LocalFaceDataSource().readAll());
      _timer = Timer.periodic(const Duration(seconds: 2), (_) => scan());
    } catch (_) {
      await camera.dispose();
      emit(const AttendanceState(status: AttendanceStatus.error));
    }
  }

  Future<void> scan() async {
    final camera = state.camera;
    if (_busy || camera == null || !camera.value.isInitialized) return;
    _busy = true;
    try {
      final employeeId = _faceService.match(
        await _faceService.createFaceId(await camera.takePicture()),
      );
      if (employeeId == null) {
        emit(AttendanceState(status: AttendanceStatus.error, camera: camera, message: AppStrings.faceNotRecognized));
      } else {
        emit(AttendanceState(status: AttendanceStatus.ready, camera: camera, resultId: employeeId, message: AppStrings.attendanceSuccess));
      }
    } catch (error) {
      emit(AttendanceState(status: AttendanceStatus.error, camera: camera, message: error.toString()));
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
