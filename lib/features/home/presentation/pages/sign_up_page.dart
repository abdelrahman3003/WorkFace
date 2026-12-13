import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kiosk_attendance/core/services/face_id_service.dart';
import '../../../../core/constants/app_strings.dart';

import '../cubit/sign_up_cubit.dart';
import 'attendance_page.dart';

class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key, required this.cameras});
  final List<CameraDescription> cameras;

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final _employeeId = TextEditingController();
  final SignUpCubit _cubit = SignUpCubit();
  final FaceIdService _faceService = FaceIdService();
  CameraController? _camera;

  @override
  void dispose() {
    _employeeId.dispose();
    _camera?.dispose();
    _faceService.dispose();
    _cubit.close();
    super.dispose();
  }

  Future<void> _continue() async {
    try {
      final valid = await _cubit.validateEmployee(_employeeId.text.trim());
      if (!valid) return;
      if (widget.cameras.isEmpty) {
        _cubit.emit(const SignUpState(
          status: SignUpStatus.failure,
          message: AppStrings.cameraUnavailable,
        ));
        return;
      }
      final description = widget.cameras.firstWhere(
        (item) => item.lensDirection == CameraLensDirection.front,
        orElse: () => widget.cameras.first,
      );
      final controller = CameraController(description, ResolutionPreset.medium,
          enableAudio: false);
      await controller.initialize();
      await controller.lockCaptureOrientation(DeviceOrientation.portraitUp);
      if (!mounted) return;
      _camera = controller;
      _cubit.emit(const SignUpState(status: SignUpStatus.capturing));
      await _faceService.initialize(const []);
      await Future<void>.delayed(const Duration(milliseconds: 800));
      await _capture();
    } catch (_) {
      _cubit.emit(const SignUpState(
        status: SignUpStatus.failure,
        message: AppStrings.faceInitializationFailed,
      ));
    }
  }

  Future<void> _capture() async {
    final camera = _camera;
    if (camera == null || !camera.value.isInitialized) return;
    Object? lastError;
    for (var attempt = 0; attempt < 5; attempt++) {
      try {
        final faceId =
            await _faceService.createFaceId(await camera.takePicture());
        await _cubit.saveFace(
            employeeId: _employeeId.text.trim(), faceId: faceId);
        return;
      } catch (error) {
        lastError = error;
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
    }
    _cubit.emit(SignUpState(status: SignUpStatus.failure, message: lastError.toString()));
  }

  @override
  Widget build(BuildContext context) => BlocProvider.value(
        value: _cubit,
        child: BlocListener<SignUpCubit, SignUpState>(
          listener: (context, state) {
            if (state.status == SignUpStatus.failure ||
                state.status == SignUpStatus.success) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(state.message ??
                      (state.status == SignUpStatus.success
                          ? AppStrings.faceIdRegistered
                          : AppStrings.registrationFailed))));
            }
          },
          child: BlocBuilder<SignUpCubit, SignUpState>(
            builder: (context, state) => Scaffold(
              backgroundColor: const Color(0xFFF6F8FA),
              appBar: AppBar(title: const Text(AppStrings.registerFaceId)),
              body: SafeArea(
                child: state.status == SignUpStatus.success
                    ? _SuccessView(cameras: widget.cameras)
                    : state.status == SignUpStatus.capturing ||
                        state.status == SignUpStatus.saving
                    ? _CaptureView(
                        camera: _camera,
                        loading: state.status == SignUpStatus.saving,
                        onCapture: _capture)
                    : _EmployeeIdView(
                        controller: _employeeId,
                        loading: state.status == SignUpStatus.validating,
                        message: state.message,
                        onContinue: _continue),
              ),
            ),
          ),
        ),
      );
}

class _EmployeeIdView extends StatelessWidget {
  const _EmployeeIdView(
      {required this.controller,
      required this.loading,
      required this.message,
      required this.onContinue});
  final TextEditingController controller;
  final bool loading;
  final String? message;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) => Center(
        child: Card(
          margin: const EdgeInsets.all(24),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.badge_outlined,
                  size: 64, color: Color(0xFF0D9488)),
              const SizedBox(height: 16),
              const Text(AppStrings.enterEmployeeId,
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              TextField(
                  controller: controller,
                  textAlign: TextAlign.center,
                  decoration: InputDecoration(
                      labelText: AppStrings.employeeId,
                      errorText:
                          message == AppStrings.employeeNotFound ? message : null)),
              const SizedBox(height: 20),
              ElevatedButton(
                  onPressed: loading ? null : onContinue,
                  child: loading
                      ? const CircularProgressIndicator()
                      : const Text(AppStrings.continueText)),
            ]),
          ),
        ),
      );
}

class _CaptureView extends StatelessWidget {
  const _CaptureView(
      {required this.camera, required this.loading, required this.onCapture});
  final CameraController? camera;
  final bool loading;
  final VoidCallback onCapture;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Stack(alignment: Alignment.center, children: [
                if (camera?.value.isInitialized == true)
                  CameraPreview(camera!)
                else
                  const ColoredBox(
                      color: Color(0xFFE2E8F0),
                      child: Center(child: CircularProgressIndicator())),
                Container(
                    width: 210,
                    height: 270,
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(105),
                        border: Border.all(
                            color: const Color(0xFF0D9488), width: 3))),
              ]),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            loading ? AppStrings.saving : AppStrings.captureFaceId,
            style: const TextStyle(
              color: Color(0xFF0D9488),
              fontWeight: FontWeight.bold,
            ),
          ),
        ]),
      );
}

class _SuccessView extends StatelessWidget {
  const _SuccessView({required this.cameras});

  final List<CameraDescription> cameras;

  @override
  Widget build(BuildContext context) => Center(
        child: Card(
          margin: const EdgeInsets.all(24),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.check_circle, color: Color(0xFF16A34A), size: 76),
                const SizedBox(height: 18),
                const Text(
                  AppStrings.registrationComplete,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute<void>(
                      builder: (_) => AttendancePage(cameras: cameras),
                    ),
                  ),
                  child: const Text(AppStrings.goToAttendance),
                ),
              ],
            ),
          ),
        ),
      );
}
