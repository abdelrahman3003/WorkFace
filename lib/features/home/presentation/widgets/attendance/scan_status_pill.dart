import 'package:flutter/material.dart';

import '../../../../../core/constants/app_strings.dart';
import '../../cubit/attendance/attendance_cubit.dart';

class ScanStatusPill extends StatelessWidget {
  const ScanStatusPill({super.key, required this.state});

  final AttendanceState state;

  @override
  Widget build(BuildContext context) {
    final Color color;
    final Color bgColor;
    final Widget leading;
    final String text;

    switch (state) {
      case AttendanceRecognized(:final feedbackMessage):
        color = const Color(0xFF16A34A);
        bgColor = const Color(0xFFDCFCE7);
        leading = Icon(Icons.check_circle_rounded, color: color, size: 18);
        text = feedbackMessage;
      case AttendanceSubmitting():
        color = const Color(0xFF16A34A);
        bgColor = const Color(0xFFDCFCE7);
        leading = Icon(Icons.check_circle_rounded, color: color, size: 18);
        text = AppStrings.faceRecognized;
      case AttendanceScanning(:final feedbackMessage):
        color = const Color(0xFF0D9488);
        bgColor = const Color(0xFFCCFBF1);
        leading = SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2, color: color),
        );
        text = feedbackMessage;
      case AttendanceReady(:final feedbackMessage, hasScanWarning: true):
        color = const Color(0xFFD97706);
        bgColor = const Color(0xFFFEF3C7);
        leading = Icon(Icons.info_outline_rounded, color: color, size: 18);
        text = feedbackMessage;
      default:
        color = const Color(0xFF334155);
        bgColor = Colors.white;
        leading = Icon(
          Icons.face_retouching_natural_rounded,
          color: color,
          size: 18,
        );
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
