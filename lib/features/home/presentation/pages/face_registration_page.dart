import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/services/face_id_service.dart';
import '../../data/models/employee.dart';
import '../cubit/sign_up/sign_up_cubit.dart';

class FaceRegistrationPage extends StatefulWidget {
  const FaceRegistrationPage({
    super.key,
    required this.cameras,
    required this.employee,
  });

  final List<CameraDescription> cameras;
  final Employee employee;

  @override
  State<FaceRegistrationPage> createState() => _FaceRegistrationPageState();
}

class _FaceRegistrationPageState extends State<FaceRegistrationPage> {
  final SignUpCubit _cubit = sl<SignUpCubit>();
  final FaceIdService _faceService = FaceIdService();
  CameraController? _camera;

  @override
  void initState() {
    super.initState();
    _initCameraAndStart();
  }

  @override
  void dispose() {
    _camera?.dispose();
    _faceService.dispose();
    _cubit.close();
    super.dispose();
  }

  Future<void> _initCameraAndStart() async {
    try {
      if (widget.cameras.isEmpty) {
        _cubit.setFailure(AppStrings.cameraUnavailable);
        return;
      }
      final description = widget.cameras.firstWhere(
        (item) => item.lensDirection == CameraLensDirection.front,
        orElse: () => widget.cameras.first,
      );
      final controller = CameraController(
        description,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await controller.initialize();
      await controller.lockCaptureOrientation(DeviceOrientation.portraitUp);
      if (!mounted) {
        await controller.dispose();
        return;
      }
      _camera = controller;
      _cubit.setCapturing(AppStrings.capturingSampleProgress(0, 3));
      final existingFaces = await _cubit.loadExistingFaces(syncRemote: true);
      await _faceService.initialize(existingFaces);
      await Future<void>.delayed(const Duration(milliseconds: 800));
      if (mounted) {
        await _capture();
      }
    } catch (_) {
      _cubit.setFailure(AppStrings.faceInitializationFailed);
    }
  }

  Future<void> _capture() async {
    final camera = _camera;
    if (camera == null || !camera.value.isInitialized) return;
    const requiredSamples = 3;
    const maxAttempts = 10;

    _cubit.setCapturing(AppStrings.capturingSampleProgress(0, requiredSamples));
    final samples = <List<double>>[];
    String? lastError;

    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      if (!mounted) return;
      try {
        final sample = await _faceService.createFaceId(
          await camera.takePicture(),
          isEnrollment: true,
        );

        final matchedEmployeeId = _faceService.match(
          sample,
          minThreshold: FaceIdService.duplicateThreshold,
        );
        if (matchedEmployeeId != null &&
            matchedEmployeeId != widget.employee.id) {
          _cubit.setFailure(AppStrings.faceAlreadyRegistered);
          return;
        }

        if (samples.isNotEmpty) {
          final consistency =
              _faceService.cosineSimilarity(samples.first, sample);
          if (consistency < FaceIdService.enrollmentConsistencyThreshold) {
            samples.clear();
            lastError = AppStrings.faceFramesInconsistent;
            _cubit.setCapturing(AppStrings.faceFramesInconsistent);
            await Future<void>.delayed(const Duration(milliseconds: 450));
            continue;
          }
        }

        samples.add(sample);
        _cubit.setCapturing(
          AppStrings.capturingSampleProgress(samples.length, requiredSamples),
        );

        if (samples.length >= requiredSamples) {
          final centroid = _faceService.averageEmbeddings(samples);
          final matchedCentroid = _faceService.match(
            centroid,
            minThreshold: FaceIdService.duplicateThreshold,
          );
          if (matchedCentroid != null &&
              matchedCentroid != widget.employee.id) {
            _cubit.setFailure(AppStrings.faceAlreadyRegistered);
            return;
          }

          await _cubit.saveFace(
            employeeId: widget.employee.id,
            faceId: centroid,
          );
          return;
        }

        await Future<void>.delayed(const Duration(milliseconds: 350));
      } on StateError catch (error) {
        lastError = error.message;
        _cubit.setCapturing(error.message);
        await Future<void>.delayed(const Duration(milliseconds: 450));
      } catch (error) {
        lastError = error.toString();
        await Future<void>.delayed(const Duration(milliseconds: 450));
      }
    }
    _cubit.setFailure(lastError ?? AppStrings.registrationFailed);
  }

  Future<void> _showSuccessDialog() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 16),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: Color(0xFF16A34A),
              size: 72,
            ),
            const SizedBox(height: 16),
            Text(
              AppStrings.faceRegistrationSuccessTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              AppStrings.faceRegistrationSuccessMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  Navigator.of(context).pop();
                },
                icon: const Icon(Icons.arrow_back_rounded),
                label: Text(AppStrings.back),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0D9488),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final employeeLabel = widget.employee.name?.isNotEmpty == true
        ? '${widget.employee.name} (${widget.employee.code ?? widget.employee.id})'
        : 'ID: ${widget.employee.code ?? widget.employee.id}';

    return BlocProvider.value(
      value: _cubit,
      child: BlocListener<SignUpCubit, SignUpState>(
        listener: (context, state) {
          if (state is SignUpSuccess) {
            _showSuccessDialog();
          } else if (state is SignUpFailure) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: const Color(0xFFDC2626),
              ),
            );
          }
        },
        child: BlocBuilder<SignUpCubit, SignUpState>(
          builder: (context, state) {
            final isSaving = state is SignUpSaving;
            final isFailed = state is SignUpFailure;
            final statusMessage = state is SignUpCapturing
                ? state.message
                : AppStrings.captureFaceId;

            return Scaffold(
              backgroundColor: const Color(0xFFF6F8FA),
              appBar: AppBar(
                title: Text(AppStrings.registerFaceId),
                backgroundColor: Colors.transparent,
                elevation: 0,
              ),
              body: SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(12),
                                border:
                                    Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: Text(
                                employeeLabel,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              width: 310,
                              height: 360,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    if (_camera?.value.isInitialized == true)
                                      SizedBox.expand(
                                        child: FittedBox(
                                          fit: BoxFit.cover,
                                          child: SizedBox(
                                            width: _camera!.value.previewSize
                                                    ?.height ??
                                                1,
                                            height: _camera!
                                                    .value.previewSize?.width ??
                                                1,
                                            child: CameraPreview(_camera!),
                                          ),
                                        ),
                                      )
                                    else
                                      const ColoredBox(
                                        color: Color(0xFFE2E8F0),
                                        child: Center(
                                            child: CircularProgressIndicator()),
                                      ),
                                    Container(
                                      width: 210,
                                      height: 270,
                                      decoration: BoxDecoration(
                                        borderRadius:
                                            BorderRadius.circular(105),
                                        border: Border.all(
                                          color: const Color(0xFF0D9488),
                                          width: 3,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            if (isSaving)
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    AppStrings.saving,
                                    style: const TextStyle(
                                      color: Color(0xFF0D9488),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              )
                            else if (isFailed)
                              ElevatedButton.icon(
                                onPressed: _capture,
                                icon: const Icon(Icons.refresh_rounded),
                                label: Text(AppStrings.captureFaceId),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF0D9488),
                                  foregroundColor: Colors.white,
                                ),
                              )
                            else
                              Text(
                                statusMessage,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Color(0xFF0D9488),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
