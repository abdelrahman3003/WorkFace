import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../../../../../core/constants/app_strings.dart';
import '../../cubit/attendance/attendance_cubit.dart';
import 'face_scan_frame.dart';
import 'scan_status_pill.dart';

class CameraPreviewCard extends StatelessWidget {
  const CameraPreviewCard({
    super.key,
    required this.camera,
    required this.state,
    required this.onBack,
  });

  final CameraController? camera;
  final AttendanceState state;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final activeCamera = camera;

    return ConstrainedBox(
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
                    if (activeCamera != null &&
                        activeCamera.value.isInitialized)
                      SizedBox.expand(
                        child: FittedBox(
                          fit: BoxFit.cover,
                          child: SizedBox(
                            width: activeCamera.value.previewSize?.height ?? 1,
                            height: activeCamera.value.previewSize?.width ?? 1,
                            child: CameraPreview(activeCamera),
                          ),
                        ),
                      )
                    else
                      const ColoredBox(
                        color: Color(0xFFE2E8F0),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    FaceScanFrame(state: state),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            ScanStatusPill(state: state),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                label: Text(AppStrings.back),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF0F172A),
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
