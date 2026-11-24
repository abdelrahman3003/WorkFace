import 'dart:math';

import 'package:camera/camera.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../controllers/enrollment_controller.dart';

class EnrollmentView extends StatefulWidget {
  final List<CameraDescription> cameras;

  const EnrollmentView({
    super.key,
    required this.cameras,
  });

  @override
  State<EnrollmentView> createState() => _EnrollmentViewState();
}

class _EnrollmentViewState extends State<EnrollmentView> {
  late final EnrollmentController _controller;
  final _formKey = GlobalKey<FormState>();
  final _idController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller = EnrollmentController();
    _controller.initCamera(widget.cameras);
  }

  @override
  void dispose() {
    _idController.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onFormSubmit() async {
    if (_formKey.currentState?.validate() ?? false) {
      final code = _idController.text.trim();
      final exists = await _controller.isEmployeeCodeExists(code);
      if (!mounted) return;
      if (exists) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('enroll_err_duplicate_id'.tr()),
            backgroundColor: const Color(0xFFDC2626),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      _controller.setEmployeeCode(code);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF0F172A)),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'enroll_appbar_title'.tr(),
          style: const TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            switch (_controller.currentStep) {
              case EnrollmentStep.inputForm:
                return _buildInputForm();
              case EnrollmentStep.capturing:
                return _buildCapturingScreen();
              case EnrollmentStep.completed:
                return _buildCompletedScreen();
              case EnrollmentStep.duplicateFaceError:
                return _buildDuplicateFaceScreen();
            }
          },
        ),
      ),
    );
  }

  Widget _buildInputForm() {
    final size = MediaQuery.of(context).size;
    final screenWidth = size.width;
    final screenHeight = size.height;

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: (screenWidth * 0.05).clamp(16.0, 32.0),
          vertical: (screenHeight * 0.025).clamp(16.0, 32.0),
        ),
        child: Container(
          constraints: BoxConstraints(
            maxWidth: min(screenWidth * 0.92, 460.0),
          ),
          padding: EdgeInsets.symmetric(
            horizontal: (screenWidth * 0.07).clamp(18.0, 32.0),
            vertical: (screenHeight * 0.04).clamp(20.0, 36.0),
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
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: (screenWidth * 0.2).clamp(65.0, 85.0),
                    height: (screenWidth * 0.2).clamp(65.0, 85.0),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0D9488).withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.badge_outlined,
                      size: (screenWidth * 0.1).clamp(36.0, 46.0),
                      color: const Color(0xFF0D9488),
                    ),
                  ),
                ),
                SizedBox(height: (screenHeight * 0.02).clamp(14.0, 22.0)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'enroll_title'.tr(),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: (screenWidth * 0.055).clamp(18.0, 24.0),
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'enroll_subtitle'.tr(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: (screenWidth * 0.036).clamp(12.5, 15.0),
                    color: const Color(0xFF64748B),
                    height: 1.3,
                  ),
                ),
                SizedBox(height: (screenHeight * 0.03).clamp(18.0, 28.0)),
                TextFormField(
                  controller: _idController,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: const Color(0xFF0F172A),
                    fontSize: (screenWidth * 0.05).clamp(17.0, 22.0),
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                  keyboardType: TextInputType.text,
                  decoration: InputDecoration(
                    labelText: 'enroll_id_label'.tr(),
                    labelStyle: TextStyle(
                      color: const Color(0xFF64748B),
                      fontSize: (screenWidth * 0.036).clamp(12.0, 15.0),
                    ),
                    prefixIcon: const Icon(Icons.pin, color: Color(0xFF0D9488)),
                    hintText: 'enroll_id_hint'.tr(),
                    hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
                    filled: true,
                    fillColor: const Color(0xFFF1F5F9),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'enroll_id_validation'.tr();
                    }
                    return null;
                  },
                ),
                SizedBox(height: (screenHeight * 0.03).clamp(18.0, 28.0)),
                ElevatedButton(
                  onPressed: _onFormSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0D9488),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: EdgeInsets.symmetric(
                      vertical: (screenHeight * 0.02).clamp(14.0, 18.0),
                      horizontal: 14.0,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.camera_alt_outlined),
                        const SizedBox(width: 8),
                        Text(
                          'enroll_btn_continue'.tr(),
                          style: TextStyle(
                            fontSize: (screenWidth * 0.042).clamp(14.0, 18.0),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCapturingScreen() {
    final size = MediaQuery.of(context).size;
    final screenWidth = size.width;
    final screenHeight = size.height;

    final cam = _controller.cameraController;

    final ovalWidth = (screenWidth * 0.52).clamp(160.0, 240.0);
    final ovalHeight = (ovalWidth * 1.28).clamp(210.0, 310.0);

    return Column(
      children: [
        // Employee ID badge (Responsive & Localized)
        Container(
          margin: EdgeInsets.symmetric(
            horizontal: (screenWidth * 0.05).clamp(16.0, 24.0),
            vertical: 8,
          ),
          padding: EdgeInsets.symmetric(
            horizontal: (screenWidth * 0.04).clamp(14.0, 20.0),
            vertical: (screenHeight * 0.012).clamp(8.0, 12.0),
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.badge_outlined,
                  color: const Color(0xFF0D9488),
                  size: (screenWidth * 0.05).clamp(18.0, 22.0),
                ),
                const SizedBox(width: 8),
                Text(
                  'enroll_badge_id'.tr(args: [_controller.employeeCode]),
                  style: TextStyle(
                    color: const Color(0xFF0F172A),
                    fontWeight: FontWeight.bold,
                    fontSize: (screenWidth * 0.045).clamp(15.0, 18.0),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Camera viewfinder
        Expanded(
          child: Padding(
            padding: EdgeInsets.all((screenWidth * 0.04).clamp(12.0, 20.0)),
            child: Stack(
              alignment: Alignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: (cam != null && cam.value.isInitialized)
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
                            child: CircularProgressIndicator(color: Color(0xFF0D9488)),
                          ),
                        ),
                ),

                // Face guide oval overlay with glowing border
                Container(
                  width: ovalWidth,
                  height: ovalHeight,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(ovalWidth / 2),
                    border: Border.all(
                      color: const Color(0xFF0D9488),
                      width: 3.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Bottom Auto-detection status card (Responsive & Localized)
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: (screenWidth * 0.05).clamp(16.0, 24.0),
            vertical: (screenHeight * 0.02).clamp(12.0, 20.0),
          ),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: (screenWidth * 0.04).clamp(14.0, 20.0),
              vertical: (screenHeight * 0.018).clamp(12.0, 18.0),
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_controller.isProcessing)
                  const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Color(0xFF0D9488),
                    ),
                  )
                else
                  Icon(
                    Icons.face_unlock_rounded,
                    color: const Color(0xFF0D9488),
                    size: (screenWidth * 0.06).clamp(22.0, 28.0),
                  ),
                const SizedBox(width: 10),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _controller.isProcessing
                          ? 'enroll_processing'.tr()
                          : 'enroll_capturing_instruction'.tr(),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: const Color(0xFF0D9488),
                        fontSize: (screenWidth * 0.04).clamp(14.0, 16.0),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCompletedScreen() {
    final size = MediaQuery.of(context).size;
    final screenWidth = size.width;
    final screenHeight = size.height;

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: (screenWidth * 0.06).clamp(20.0, 36.0),
          vertical: (screenHeight * 0.03).clamp(16.0, 32.0),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.check_circle_rounded,
              color: const Color(0xFF16A34A),
              size: (screenWidth * 0.22).clamp(65.0, 95.0),
            ),
            SizedBox(height: (screenHeight * 0.025).clamp(16.0, 26.0)),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'enroll_completed_title'.tr(),
                style: TextStyle(
                  color: const Color(0xFF0F172A),
                  fontSize: (screenWidth * 0.062).clamp(20.0, 26.0),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Text(
                'enroll_completed_desc'.tr(args: [_controller.employeeCode]),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: const Color(0xFF64748B),
                  fontSize: (screenWidth * 0.038).clamp(13.0, 16.0),
                  height: 1.4,
                ),
              ),
            ),
            SizedBox(height: (screenHeight * 0.04).clamp(24.0, 40.0)),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0D9488),
                foregroundColor: Colors.white,
                minimumSize: Size(min(screenWidth * 0.65, 240.0), 50),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'enroll_btn_home'.tr(),
                  style: TextStyle(
                    fontSize: (screenWidth * 0.04).clamp(14.0, 16.0),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => _controller.resetForm(),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'enroll_btn_another'.tr(),
                  style: TextStyle(
                    color: const Color(0xFF0D9488),
                    fontSize: (screenWidth * 0.038).clamp(13.0, 15.0),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDuplicateFaceScreen() {
    final size = MediaQuery.of(context).size;
    final screenWidth = size.width;
    final screenHeight = size.height;
    final dup = _controller.duplicateEmployee;
    final dupName = dup?.name ?? '';
    final dupCode = dup?.code ?? '';

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: (screenWidth * 0.06).clamp(20.0, 36.0),
          vertical: (screenHeight * 0.03).clamp(16.0, 32.0),
        ),
        child: Container(
          constraints: BoxConstraints(maxWidth: min(screenWidth * 0.92, 460.0)),
          padding: EdgeInsets.symmetric(
            horizontal: (screenWidth * 0.06).clamp(20.0, 32.0),
            vertical: (screenHeight * 0.035).clamp(20.0, 32.0),
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFFCA5A5)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: (screenWidth * 0.2).clamp(65.0, 85.0),
                height: (screenWidth * 0.2).clamp(65.0, 85.0),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFF87171), width: 2),
                ),
                child: Icon(
                  Icons.person_off_rounded,
                  color: const Color(0xFFDC2626),
                  size: (screenWidth * 0.1).clamp(36.0, 48.0),
                ),
              ),
              SizedBox(height: (screenHeight * 0.02).clamp(14.0, 22.0)),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'enroll_duplicate_title'.tr(),
                  style: TextStyle(
                    color: const Color(0xFFDC2626),
                    fontSize: (screenWidth * 0.055).clamp(19.0, 24.0),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'enroll_duplicate_desc'.tr(args: [dupName, dupCode]),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: const Color(0xFF475569),
                  fontSize: (screenWidth * 0.038).clamp(13.0, 16.0),
                  height: 1.45,
                ),
              ),
              SizedBox(height: (screenHeight * 0.03).clamp(20.0, 32.0)),
              ElevatedButton.icon(
                onPressed: () => _controller.retryCapture(),
                icon: const Icon(Icons.refresh_rounded, size: 20),
                label: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'enroll_btn_retry'.tr(),
                    style: TextStyle(
                      fontSize: (screenWidth * 0.04).clamp(14.0, 16.0),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0D9488),
                  foregroundColor: Colors.white,
                  minimumSize: Size(min(screenWidth * 0.7, 260.0), 48),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => _controller.resetForm(),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'enroll_btn_home'.tr(),
                    style: TextStyle(
                      color: const Color(0xFF64748B),
                      fontSize: (screenWidth * 0.038).clamp(13.0, 15.0),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
