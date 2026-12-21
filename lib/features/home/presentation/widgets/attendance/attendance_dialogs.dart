import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../core/constants/app_strings.dart';
import '../../cubit/attendance/attendance_cubit.dart';

class AttendanceDialogs {
  const AttendanceDialogs._();

  static void showLoading(BuildContext context) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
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
    );
  }

  static void dismissLoading(BuildContext context) {
    Navigator.of(context, rootNavigator: true)
        .popUntil((route) => route is! PopupRoute);
  }

  static Future<void> showSuccess(
    BuildContext context, {
    required AttendanceSuccess state,
    required VoidCallback onBack,
    required VoidCallback onAnotherEmployee,
  }) {
    final employeeInfo = state.employeeName.isNotEmpty
        ? '${state.employeeName} (${state.resultId})'
        : 'ID: ${state.resultId}';
    final dateStr = DateFormat('yyyy-MM-dd', 'en').format(state.timestamp);
    final timeStr = DateFormat('hh:mm:ss a', context.locale.languageCode)
        .format(state.timestamp);

    final (dialogIcon, dialogColor, dialogTitle) = state.isOfflineSaved
        ? (
            Icons.cloud_off_rounded,
            const Color(0xFF0284C7),
            AppStrings.offlineSavedTitle,
          )
        : state.isCheckOut
            ? (
                Icons.logout_rounded,
                const Color(0xFFD97706),
                AppStrings.checkOutTitle,
              )
            : (
                Icons.check_circle_rounded,
                const Color(0xFF16A34A),
                AppStrings.checkInTitle,
              );

    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 16),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(dialogIcon, color: dialogColor, size: 72),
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
            const SizedBox(height: 8),
            Text(
              state.message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 16),
            _TimestampDetailsCard(dateStr: dateStr, timeStr: timeStr),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.of(dialogContext).pop();
                      onBack();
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
                      onAnotherEmployee();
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

  static Future<void> showError(
    BuildContext context, {
    required String message,
    required VoidCallback onConfirm,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(AppStrings.failed),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              onConfirm();
            },
            child: Text(AppStrings.ok),
          ),
        ],
      ),
    );
  }
}

class _TimestampDetailsCard extends StatelessWidget {
  const _TimestampDetailsCard({
    required this.dateStr,
    required this.timeStr,
  });

  final String dateStr;
  final String timeStr;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          _InfoRow(label: AppStrings.dateLabel, value: dateStr),
          const SizedBox(height: 6),
          _InfoRow(label: AppStrings.timeLabel, value: timeStr),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: Color(0xFF64748B),
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            color: Color(0xFF0F172A),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
