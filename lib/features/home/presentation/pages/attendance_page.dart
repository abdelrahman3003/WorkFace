import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/di/service_locator.dart';
import '../cubit/attendance/attendance_cubit.dart';
import '../widgets/attendance/attendance_dialogs.dart';
import '../widgets/attendance/camera_preview_card.dart';

class AttendancePage extends StatelessWidget {
  const AttendancePage({
    super.key,
    required this.cameras,
    this.isCheckOut = false,
  });

  final List<CameraDescription> cameras;
  final bool isCheckOut;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<AttendanceCubit>(
        param1: cameras,
        param2: isCheckOut,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFFF6F8FA),
        appBar: AppBar(
          title: Text(
            isCheckOut ? AppStrings.checkOutTitle : AppStrings.checkInTitle,
          ),
        ),
        body: BlocConsumer<AttendanceCubit, AttendanceState>(
          listener: (context, state) {
            if (state is AttendanceSubmitting) {
              AttendanceDialogs.showLoading(context);
            } else if (state is AttendanceSuccess) {
              AttendanceDialogs.dismissLoading(context);
              AttendanceDialogs.showSuccess(
                context,
                state: state,
                onBack: () => Navigator.of(context).pop(),
                onAnotherEmployee: () =>
                    context.read<AttendanceCubit>().resumeScanning(),
              );
            } else if (state is AttendanceError && !state.isCameraError) {
              AttendanceDialogs.dismissLoading(context);
              AttendanceDialogs.showError(
                context,
                message: state.message,
                onConfirm: () =>
                    context.read<AttendanceCubit>().resumeScanning(),
              );
            }
          },
          buildWhen: (_, current) =>
              current is! AttendanceError || current.isCameraError,
          builder: (context, state) {
            if (state is AttendanceError && state.isCameraError) {
              return Center(child: Text(state.message));
            }

            CameraController? camera;
            if (state is AttendanceReady) camera = state.camera;
            if (state is AttendanceScanning) camera = state.camera;
            if (state is AttendanceRecognized) camera = state.camera;
            if (state is AttendanceSubmitting) camera = state.camera;
            if (state is AttendanceSuccess) camera = state.camera;

            return SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: CameraPreviewCard(
                    camera: camera,
                    state: state,
                    onBack: () => Navigator.of(context).pop(),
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
