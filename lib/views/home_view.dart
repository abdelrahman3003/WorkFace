import 'dart:math';

import 'package:camera/camera.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'enrollment_view.dart';
import 'kiosk_view.dart';

class HomeView extends StatelessWidget {
  final List<CameraDescription> cameras;

  const HomeView({
    super.key,
    required this.cameras,
  });

  void _navigateToAttend(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => KioskView(cameras: cameras),
      ),
    );
  }

  void _navigateToEnrollment(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EnrollmentView(cameras: cameras),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final screenWidth = size.width;
    final screenHeight = size.height;

    // Responsive dimensions
    final cardPaddingH = (screenWidth * 0.07).clamp(18.0, 32.0);
    final cardPaddingV = (screenHeight * 0.04).clamp(20.0, 40.0);
    final iconContainerSize = (screenWidth * 0.22).clamp(68.0, 96.0);
    final iconSize = (screenWidth * 0.12).clamp(38.0, 52.0);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FA),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: (screenWidth * 0.05).clamp(16.0, 32.0),
              vertical: (screenHeight * 0.03).clamp(16.0, 32.0),
            ),
            child: Container(
              constraints: BoxConstraints(
                maxWidth: min(screenWidth * 0.92, 440.0),
              ),
              padding: EdgeInsets.symmetric(
                horizontal: cardPaddingH,
                vertical: cardPaddingV,
              ),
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
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // App Icon
                  Center(
                    child: Container(
                      width: iconContainerSize,
                      height: iconContainerSize,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0D9488).withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.face_retouching_natural_rounded,
                        size: iconSize,
                        color: const Color(0xFF0D9488),
                      ),
                    ),
                  ),

                  SizedBox(height: (screenHeight * 0.025).clamp(16.0, 26.0)),

                  // Title (Responsive & Localized)
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'home_title'.tr(),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: const Color(0xFF0F172A),
                        fontSize: (screenWidth * 0.06).clamp(18.0, 26.0),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Subtitle (Responsive & Localized)
                  Text(
                    'home_subtitle'.tr(),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: const Color(0xFF64748B),
                      fontSize: (screenWidth * 0.038).clamp(13.0, 16.0),
                      height: 1.3,
                    ),
                  ),

                  SizedBox(height: (screenHeight * 0.04).clamp(24.0, 40.0)),

                  // Primary Big Button: Attend / Check-Out (Responsive & Localized)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => _navigateToAttend(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0D9488),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: EdgeInsets.symmetric(
                          vertical: (screenHeight * 0.022).clamp(14.0, 20.0),
                          horizontal: 16.0,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.camera_front_rounded,
                              size: (screenWidth * 0.065).clamp(22.0, 28.0),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'home_btn_attend'.tr(),
                              style: TextStyle(
                                fontSize: (screenWidth * 0.046).clamp(15.0, 20.0),
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  SizedBox(height: (screenHeight * 0.02).clamp(12.0, 18.0)),

                  // Text Button: Register new employee (Responsive & Localized)
                  Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: TextButton.icon(
                        onPressed: () => _navigateToEnrollment(context),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        ),
                        icon: Icon(
                          Icons.person_add_alt_outlined,
                          size: (screenWidth * 0.045).clamp(16.0, 20.0),
                          color: const Color(0xFF0D9488),
                        ),
                        label: Text(
                          'home_btn_enroll'.tr(),
                          style: TextStyle(
                            color: const Color(0xFF0D9488),
                            fontSize: (screenWidth * 0.038).clamp(13.0, 16.0),
                            fontWeight: FontWeight.w600,
                          ),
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
  }
}
