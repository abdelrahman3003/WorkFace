import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_strings.dart';
import '../cubit/attendance_cubit.dart';

class AttendancePage extends StatelessWidget {
  const AttendancePage({super.key, required this.cameras});
  final List<CameraDescription> cameras;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => AttendanceCubit(cameras),
        child: Scaffold(
          backgroundColor: const Color(0xFFF6F8FA),
          appBar: AppBar(title: const Text(AppStrings.attendance)),
          body: BlocListener<AttendanceCubit, AttendanceState>(
            listener: (context, state) {
              if (state.message == null) return;
              showDialog<void>(
                context: context,
                builder: (_) => AlertDialog(
                  title: Text(state.status == AttendanceStatus.error ? AppStrings.failed : AppStrings.success),
                  content: Text(state.message!),
                  actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text(AppStrings.ok))],
                ),
              );
            },
            child: BlocBuilder<AttendanceCubit, AttendanceState>(
            builder: (context, state) {
              if (state.status == AttendanceStatus.error) {
                return const Center(child: Text(AppStrings.cameraUnavailable));
              }
              final camera = state.camera;
              return SafeArea(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                if (camera != null && camera.value.isInitialized)
                                  SizedBox.expand(child: CameraPreview(camera))
                                else
                                  const ColoredBox(
                                    color: Color(0xFFE2E8F0),
                                    child: Center(child: CircularProgressIndicator()),
                                  ),
                                Container(
                                  width: 210,
                                  height: 270,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(105),
                                    border: Border.all(color: const Color(0xFF0D9488), width: 3),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        const Text(AppStrings.attendanceScanInstruction),
                      ],
                    ),
                  ),
                ),
              );
            },
            ),
          ),
        ),
      );
}
