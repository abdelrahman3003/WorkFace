import 'package:camera/camera.dart';
import 'package:flutter/services.dart';

import '../constants/app_strings.dart';
import '../utils/repo_result.dart';

class CameraService {
  CameraController? _controller;

  CameraController? get controller => _controller;

  bool get isInitialized =>
      _controller != null && _controller!.value.isInitialized;

  Future<RepoResult<CameraController>> initializeFrontCamera(
    List<CameraDescription> cameras, {
    ResolutionPreset resolution = ResolutionPreset.high,
  }) async {
    if (cameras.isEmpty) {
      return RepoResult.failure(AppStrings.cameraUnavailable);
    }

    final description = cameras.firstWhere(
      (item) => item.lensDirection == CameraLensDirection.front,
      orElse: () => cameras.first,
    );

    final controller = CameraController(
      description,
      resolution,
      enableAudio: false,
    );

    try {
      await controller.initialize();
      await controller.lockCaptureOrientation(DeviceOrientation.portraitUp);
      await _controller?.dispose();
      _controller = controller;
      return RepoResult.success(controller);
    } catch (_) {
      await controller.dispose();
      return RepoResult.failure(AppStrings.cameraInitializationFailed);
    }
  }

  Future<RepoResult<XFile>> takePicture() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return RepoResult.failure(AppStrings.cameraUnavailable);
    }
    try {
      return RepoResult.success(await controller.takePicture());
    } catch (error) {
      return RepoResult.failure(error.toString());
    }
  }

  Future<void> dispose() async {
    final controller = _controller;
    _controller = null;
    await controller?.dispose();
  }
}
