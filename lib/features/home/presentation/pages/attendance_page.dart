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

    final timestamp = state.timestamp ?? DateTime.now();
    final dateStr = DateFormat('yyyy-MM-dd', 'en').format(timestamp);
    final timeStr =
        DateFormat('hh:mm:ss a', context.locale.languageCode).format(timestamp);

    final IconData dialogIcon;
    final Color dialogColor;
    final String dialogTitle;

    if (state.isOfflineSaved) {
      dialogIcon = Icons.cloud_off_rounded;
      dialogColor = const Color(0xFF0284C7);
      dialogTitle = AppStrings.offlineSavedTitle;
    } else if (state.isIgnored) {
      dialogIcon = Icons.info_outline_rounded;
      dialogColor = const Color(0xFFD97706);
      dialogTitle = AppStrings.punchIgnoredTitle;
    } else if (state.isCheckOut) {
      dialogIcon = Icons.logout_rounded;
      dialogColor = const Color(0xFFD97706);
      dialogTitle = AppStrings.checkOutTitle;
    } else {
      dialogIcon = Icons.check_circle_rounded;
      dialogColor = const Color(0xFF16A34A);
      dialogTitle = AppStrings.checkInTitle;
    }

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
              dialogIcon,
              color: dialogColor,
              size: 72,
            ),
            const SizedBox(height: 16),
            Text(
              dialogTitle,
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
                              SizedBox(
                                width: 310,
                                height: 360,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(20),
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      if (camera != null &&
                                          camera.value.isInitialized)
                                        SizedBox.expand(
                                          child: FittedBox(
                                            fit: BoxFit.cover,
                                            child: SizedBox(
                                              width: camera.value.previewSize
                                                      ?.height ??
                                                  1,
                                              height: camera.value.previewSize
                                                      ?.width ??
                                                  1,
                                              child: CameraPreview(camera),
                                            ),
                                          ),
                                        )
                                      else
                                        const ColoredBox(
                                          color: Color(0xFFE2E8F0),
                                          child: Center(
                                              child:
                                                  CircularProgressIndicator()),
                                        ),
                                      _FaceScanFrame(state: state),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              _ScanStatusPill(state: state),
                              const SizedBox(height: 14),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: () => Navigator.of(context).pop(),
                                  icon: const Icon(Icons.arrow_back_rounded,
                                      size: 18),
                                  label: Text(AppStrings.back),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: const Color(0xFF0F172A),
                                    side: const BorderSide(
                                        color: Color(0xFFCBD5E1)),
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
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

class _FaceScanFrame extends StatefulWidget {
  const _FaceScanFrame({required this.state});
  final AttendanceState state;

  @override
  State<_FaceScanFrame> createState() => _FaceScanFrameState();
}

class _FaceScanFrameState extends State<_FaceScanFrame>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isRecognized = widget.state.status == AttendanceStatus.recognized ||
        widget.state.status == AttendanceStatus.submitting;
    final isScanning = widget.state.status == AttendanceStatus.scanning;
    final isFailed = widget.state.scanMatched == false;

    final borderColor = isRecognized
        ? const Color(0xFF16A34A)
        : isFailed
            ? const Color(0xFFD97706)
            : const Color(0xFF0D9488);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: 210,
      height: 270,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(105),
        border: Border.all(color: borderColor, width: isRecognized ? 4 : 3),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(105),
        child: isRecognized
            ? Center(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF16A34A).withValues(alpha: 0.85),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: 40,
                  ),
                ),
              )
            : (isScanning || widget.state.status == AttendanceStatus.ready)
                ? AnimatedBuilder(
                    animation: _controller,
                    builder: (_, __) => Align(
                      alignment: Alignment(0, -0.8 + (_controller.value * 1.6)),
                      child: Container(
                        height: 3,
                        margin: const EdgeInsets.symmetric(horizontal: 18),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(2),
                          gradient: LinearGradient(
                            colors: [
                              borderColor.withValues(alpha: 0.0),
                              borderColor.withValues(alpha: 0.9),
                              borderColor.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                : null,
      ),
    );
  }
}

class _ScanStatusPill extends StatelessWidget {
  const _ScanStatusPill({required this.state});
  final AttendanceState state;

  @override
  Widget build(BuildContext context) {
    final isRecognized = state.status == AttendanceStatus.recognized ||
        state.status == AttendanceStatus.submitting;
    final isScanning = state.status == AttendanceStatus.scanning;
    final isNotMatched = state.scanMatched == false;

    final Color color;
    final Color bgColor;
    final Widget leading;
    final String text;

    if (isRecognized) {
      color = const Color(0xFF16A34A);
      bgColor = const Color(0xFFDCFCE7);
      leading = Icon(Icons.check_circle_rounded, color: color, size: 18);
      text = state.scanFeedback ?? AppStrings.faceRecognized;
    } else if (isScanning) {
      color = const Color(0xFF0D9488);
      bgColor = const Color(0xFFCCFBF1);
      leading = SizedBox(
        width: 16,
        height: 16,
        child: CircularProgressIndicator(strokeWidth: 2, color: color),
      );
      text = state.scanFeedback ?? AppStrings.scanningFace;
    } else if (isNotMatched && state.scanFeedback != null) {
      color = const Color(0xFFD97706);
      bgColor = const Color(0xFFFEF3C7);
      leading = Icon(Icons.info_outline_rounded, color: color, size: 18);
      text = state.scanFeedback!;
    } else {
      color = const Color(0xFF334155);
      bgColor = Colors.white;
      leading = Icon(Icons.face_retouching_natural_rounded,
          color: color, size: 18);
      text = AppStrings.attendanceScanInstruction;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          leading,
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: color,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
