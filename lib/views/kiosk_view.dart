import 'dart:math';

import 'package:camera/camera.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../controllers/kiosk_controller.dart';

class KioskView extends StatefulWidget {
  final List<CameraDescription> cameras;

  const KioskView({
    super.key,
    required this.cameras,
  });

  @override
  State<KioskView> createState() => _KioskViewState();
}

class _KioskViewState extends State<KioskView> {
  late final KioskController _controller;
  bool _isDialogShowing = false;

  @override
  void initState() {
    super.initState();
    _controller = KioskController();
    _controller.onPunchSuccess = _handlePunchSuccess;
    _controller.initialize(widget.cameras);
  }

  void _handlePunchSuccess(PunchEvent event) {
    if (!mounted || _isDialogShowing) return;
    _isDialogShowing = true;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        return _PunchSuccessDialog(
          event: event,
          onAnotherOperation: () {
            if (_isDialogShowing) {
              _isDialogShowing = false;
              Navigator.of(dialogCtx).pop();
              _controller.resumeAfterPunch();
            }
          },
        );
      },
    ).then((_) {
      if (_isDialogShowing) {
        _isDialogShowing = false;
        _controller.resumeAfterPunch();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final screenWidth = size.width;
    final screenHeight = size.height;

    // Responsive sizing
    final containerMaxWidth = min(screenWidth * 0.92, 460.0);
    final maxCameraHeight = (screenHeight * 0.54).clamp(260.0, 480.0);
    final cameraHeight = min(containerMaxWidth * (4 / 3), maxCameraHeight);
    final ovalWidth = (containerMaxWidth * 0.52).clamp(160.0, 220.0);
    final ovalHeight = (ovalWidth * 1.28).clamp(210.0, 280.0);
    final statusFontSize = (screenWidth * 0.048).clamp(16.0, 21.0);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF0F172A)),
          tooltip: 'kiosk_back'.tr(),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'kiosk_title'.tr(),
            style: TextStyle(
              color: const Color(0xFF0F172A),
              fontSize: (screenWidth * 0.05).clamp(17.0, 21.0),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final cam = _controller.cameraController;

            return Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: (screenWidth * 0.04).clamp(14.0, 24.0),
                  vertical: (screenHeight * 0.015).clamp(8.0, 20.0),
                ),
                child: Container(
                  constraints: BoxConstraints(maxWidth: containerMaxWidth),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Camera viewfinder (Responsive Height & Clip)
                      SizedBox(
                        height: cameraHeight,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(24),
                              child: (cam != null &&
                                      _controller.isReady &&
                                      cam.value.isInitialized)
                                  ? SizedBox.expand(
                                      child: FittedBox(
                                        fit: BoxFit.cover,
                                        child: SizedBox(
                                          width: cam.value.previewSize?.height ?? 1,
                                          height: cam.value.previewSize?.width ?? 1,
                                          child: CameraPreview(cam),
                                        ),
                                      ),
                                    )
                                  : Container(
                                      color: const Color(0xFFE2E8F0),
                                      child: const Center(
                                        child: CircularProgressIndicator(
                                          color: Color(0xFF0D9488),
                                        ),
                                      ),
                                    ),
                            ),

                            // Oval face guide overlay with glowing border
                            Container(
                              width: ovalWidth,
                              height: ovalHeight,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(ovalWidth / 2),
                                border: Border.all(
                                  color: _controller.isBusy
                                      ? const Color(0xFF0D9488)
                                      : const Color(0xFF0D9488).withValues(alpha: 0.6),
                                  width: _controller.isBusy ? 3.5 : 2.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: (screenHeight * 0.022).clamp(14.0, 24.0)),

                      // Status feedback message card (Responsive Text & Padding)
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: (screenWidth * 0.05).clamp(16.0, 24.0),
                          vertical: (screenHeight * 0.02).clamp(14.0, 20.0),
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: const Color(0xFFE2E8F0),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 15,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child: Text(
                            _controller.statusMessage,
                            key: ValueKey<String>(_controller.statusMessage),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _controller.statusColor,
                              fontSize: statusFontSize,
                              fontWeight: FontWeight.bold,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ),
                    ],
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

class _PunchSuccessDialog extends StatelessWidget {
  final PunchEvent event;
  final VoidCallback onAnotherOperation;

  const _PunchSuccessDialog({
    required this.event,
    required this.onAnotherOperation,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final screenWidth = size.width;
    final screenHeight = size.height;
    final isCheckIn = event.isCheckIn;

    final primaryColor =
        isCheckIn ? const Color(0xFF16A34A) : const Color(0xFFD97706);
    final lightBgColor =
        isCheckIn ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7);
    final borderColor =
        isCheckIn ? const Color(0xFF86EFAC) : const Color(0xFFFDE68A);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: Colors.white,
      elevation: 12,
      insetPadding: EdgeInsets.symmetric(
        horizontal: (screenWidth * 0.06).clamp(16.0, 32.0),
        vertical: (screenHeight * 0.04).clamp(16.0, 32.0),
      ),
      child: Container(
        constraints: BoxConstraints(maxWidth: min(screenWidth * 0.9, 440.0)),
        padding: EdgeInsets.symmetric(
          horizontal: (screenWidth * 0.06).clamp(18.0, 30.0),
          vertical: (screenHeight * 0.035).clamp(18.0, 28.0),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Prominent Operation Icon
            Container(
              width: (screenWidth * 0.2).clamp(65.0, 85.0),
              height: (screenWidth * 0.2).clamp(65.0, 85.0),
              decoration: BoxDecoration(
                color: lightBgColor,
                shape: BoxShape.circle,
                border: Border.all(color: borderColor, width: 2),
              ),
              child: Icon(
                isCheckIn
                    ? Icons.login_rounded
                    : Icons.logout_rounded,
                color: primaryColor,
                size: (screenWidth * 0.1).clamp(36.0, 48.0),
              ),
            ),
            SizedBox(height: (screenHeight * 0.02).clamp(12.0, 20.0)),

            // Operation Title (e.g. تم تسجيل الحضور / تم تسجيل الانصراف)
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                isCheckIn
                    ? 'punch_dialog_check_in_title'.tr()
                    : 'punch_dialog_check_out_title'.tr(),
                style: TextStyle(
                  color: primaryColor,
                  fontSize: (screenWidth * 0.058).clamp(19.0, 24.0),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 6),

            // Employee Name Greeting
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                isCheckIn
                    ? 'punch_dialog_welcome'.tr(args: [event.employee.name])
                    : 'punch_dialog_goodbye'.tr(args: [event.employee.name]),
                style: TextStyle(
                  color: const Color(0xFF0F172A),
                  fontSize: (screenWidth * 0.05).clamp(16.0, 20.0),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            SizedBox(height: (screenHeight * 0.02).clamp(12.0, 18.0)),

            // Explanation Details Box
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'punch_dialog_emp_id'.tr(args: [event.employee.code]),
                        style: TextStyle(
                          color: const Color(0xFF475569),
                          fontSize: (screenWidth * 0.038).clamp(13.0, 15.0),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'punch_dialog_time'.tr(args: [event.time]),
                        style: TextStyle(
                          color: const Color(0xFF475569),
                          fontSize: (screenWidth * 0.038).clamp(13.0, 15.0),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isCheckIn
                        ? 'punch_dialog_check_in_desc'.tr()
                        : 'punch_dialog_check_out_desc'.tr(),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: const Color(0xFF64748B),
                      fontSize: (screenWidth * 0.035).clamp(12.0, 14.0),
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: (screenHeight * 0.025).clamp(16.0, 24.0)),

            // Button to perform another operation immediately
            ElevatedButton.icon(
              onPressed: onAnotherOperation,
              icon: const Icon(Icons.refresh_rounded, size: 20),
              label: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'punch_dialog_btn_another'.tr(),
                  style: TextStyle(
                    fontSize: (screenWidth * 0.042).clamp(14.0, 17.0),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0D9488),
                foregroundColor: Colors.white,
                minimumSize: Size(min(screenWidth * 0.75, 260.0), 50),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
