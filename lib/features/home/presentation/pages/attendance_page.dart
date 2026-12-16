import 'package:camera/camera.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_strings.dart';
import '../cubit/attendance_cubit.dart';

class AttendancePage extends StatefulWidget {
  const AttendancePage({
    super.key,
    required this.cameras,
    this.isCheckOut = false,
  });

  final List<CameraDescription> cameras;
  final bool isCheckOut;

  @override
  State<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage> {
  bool _isLoadingDialogOpen = false;

  void _showLoadingDialog(BuildContext context) {
    if (_isLoadingDialogOpen) return;
    _isLoadingDialogOpen = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: Color(0xFF0D9488)),
              const SizedBox(height: 18),
              Text(
                AppStrings.recordingAttendance,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0F172A),
                ),
              ),
            ],
          ),
        ),
      ),
    ).then((_) {
      _isLoadingDialogOpen = false;
    });
  }

  void _dismissLoadingDialog(BuildContext context) {
    if (!_isLoadingDialogOpen) return;
    _isLoadingDialogOpen = false;
    Navigator.of(context, rootNavigator: true).pop();
  }

  Future<void> _showSuccessDialog(
    BuildContext context,
    AttendanceState state,
  ) async {
    final cubit = context.read<AttendanceCubit>();
    final employeeInfo = state.employeeName?.isNotEmpty == true
        ? '${state.employeeName} (${state.resultId ?? ''})'
        : (state.resultId != null ? 'ID: ${state.resultId}' : null);

    final isCheckOut = state.isCheckOut;
    final timestamp = state.timestamp ?? DateTime.now();
    final dateStr = DateFormat('yyyy-MM-dd', 'en').format(timestamp);
    final timeStr =
        DateFormat('hh:mm:ss a', context.locale.languageCode).format(timestamp);

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 16),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isCheckOut ? Icons.logout_rounded : Icons.check_circle_rounded,
              color: isCheckOut
                  ? const Color(0xFFD97706)
                  : const Color(0xFF16A34A),
              size: 72,
            ),
            const SizedBox(height: 16),
            Text(
              isCheckOut ? AppStrings.checkOutTitle : AppStrings.checkInTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
              ),
            ),
            if (employeeInfo != null) ...[
              const SizedBox(height: 8),
              Text(
                employeeInfo,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0D9488),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              state.message ?? AppStrings.attendanceSuccess,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppStrings.dateLabel,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        dateStr,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF0F172A),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppStrings.timeLabel,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        timeStr,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF0F172A),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.of(dialogContext).pop();
                      Navigator.of(context).pop();
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF0F172A),
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(AppStrings.back),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(dialogContext).pop();
                      cubit.resumeScanning();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0D9488),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      AppStrings.anotherEmployee,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showErrorDialog(
    BuildContext context,
    AttendanceState state,
  ) async {
    final cubit = context.read<AttendanceCubit>();
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(AppStrings.failed),
        content: Text(state.message!),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              cubit.resumeScanning();
            },
            child: Text(AppStrings.ok),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => AttendanceCubit(
          widget.cameras,
          isCheckOut: widget.isCheckOut,
        ),
        child: Scaffold(
          backgroundColor: const Color(0xFFF6F8FA),
          appBar: AppBar(
            title: Text(
              widget.isCheckOut
                  ? AppStrings.checkOutTitle
                  : AppStrings.checkInTitle,
            ),
          ),
          body: BlocListener<AttendanceCubit, AttendanceState>(
            listener: (context, state) {
              if (state.status == AttendanceStatus.submitting) {
                _showLoadingDialog(context);
              } else if (state.status == AttendanceStatus.success) {
                _dismissLoadingDialog(context);
                _showSuccessDialog(context, state);
              } else if (state.status == AttendanceStatus.error &&
                  state.message != null) {
                _dismissLoadingDialog(context);
                _showErrorDialog(context, state);
              }
            },
            child: BlocBuilder<AttendanceCubit, AttendanceState>(
              builder: (context, state) {
                final camera = state.camera;
                if (state.status == AttendanceStatus.error && camera == null) {
                  return Center(child: Text(AppStrings.cameraUnavailable));
                }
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
                                  if (camera != null &&
                                      camera.value.isInitialized)
                                    SizedBox.expand(
                                        child: CameraPreview(camera))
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
                                      borderRadius: BorderRadius.circular(105),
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
                          const SizedBox(height: 18),
                          Text(AppStrings.attendanceScanInstruction),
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
