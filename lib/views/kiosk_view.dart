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

  @override
  void initState() {
    super.initState();
    _controller = KioskController();
    _controller.initialize(widget.cameras);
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
