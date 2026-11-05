import 'package:camera/camera.dart';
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

  void _onFormSubmit() {
    if (_formKey.currentState?.validate() ?? false) {
      _controller.setEmployeeCode(_idController.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('تسجيل موظف جديد لأول مرة'),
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
            }
          },
        ),
      ),
    );
  }

  Widget _buildInputForm() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28.0),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 500),
          padding: const EdgeInsets.all(28.0),
          decoration: BoxDecoration(
            color: const Color(0xFF1E1E1E),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white12),
          ),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.badge_outlined,
                  size: 64,
                  color: Colors.tealAccent,
                ),
                const SizedBox(height: 16),
                const Text(
                  'تسجيل موظف جديد',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'أدخل رقم الموظف (ID) فقط، وسيتم التقاط بصمة الوجه تلقائياً',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: Colors.white60),
                ),
                const SizedBox(height: 28),
                TextFormField(
                  controller: _idController,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                  keyboardType: TextInputType.text,
                  decoration: InputDecoration(
                    labelText: 'رقم الموظف / Employee ID',
                    labelStyle: const TextStyle(color: Colors.white70),
                    prefixIcon: const Icon(Icons.pin, color: Colors.tealAccent),
                    hintText: 'مثال: 101 أو EMP-05',
                    hintStyle: const TextStyle(color: Colors.white30, fontSize: 14),
                    filled: true,
                    fillColor: const Color(0xFF2A2A2A),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'يرجى إدخال رقم الموظف (ID)';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 28),
                ElevatedButton(
                  onPressed: _onFormSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.tealAccent.shade700,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.camera_alt_outlined),
                      SizedBox(width: 10),
                      Text(
                        'متابعة للكشف التلقائي عن الوجه',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ],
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
    final cam = _controller.cameraController;
    final isCameraReady = cam != null && cam.value.isInitialized;

    return Column(
      children: [
        // Employee ID badge
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF1E1E1E),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.tealAccent.withOpacity(0.3)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.badge_outlined, color: Colors.tealAccent, size: 20),
              const SizedBox(width: 8),
              Text(
                'رقم الموظف (ID): ${_controller.employeeCode}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ],
          ),
        ),

        // Camera viewfinder
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Stack(
              alignment: Alignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: (isCameraReady && cam != null)
                      ? FittedBox(
                          fit: BoxFit.cover,
                          child: SizedBox(
                            width: cam.value.previewSize?.height ?? 1,
                            height: cam.value.previewSize?.width ?? 1,
                            child: CameraPreview(cam),
                          ),
                        )
                      : const Center(
                          child: CircularProgressIndicator(color: Colors.tealAccent),
                        ),
                ),

                // Face guide oval overlay with glowing border
                Container(
                  width: 240,
                  height: 310,
                  decoration: BoxDecoration(
                    shape: BoxShape.rectangle,
                    borderRadius: BorderRadius.circular(120),
                    border: Border.all(
                      color: _controller.isProcessing
                          ? Colors.tealAccent
                          : Colors.tealAccent.withOpacity(0.6),
                      width: 3.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Bottom Auto-detection status card (Hands-Free, no button needed)
        Padding(
          padding: const EdgeInsets.all(20.0),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.tealAccent.withOpacity(0.12),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.tealAccent.withOpacity(0.3)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_controller.isProcessing)
                  const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.tealAccent,
                    ),
                  )
                else
                  const Icon(
                    Icons.face_unlock_rounded,
                    color: Colors.tealAccent,
                    size: 28,
                  ),
                const SizedBox(width: 14),
                Flexible(
                  child: Text(
                    _controller.isProcessing
                        ? 'تم كشف الوجه، جاري حفظ البصمة...'
                        : 'انظر داخل الإطار، سيتم الالتقاط تلقائياً',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.tealAccent,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: Colors.greenAccent,
              size: 100,
            ),
            const SizedBox(height: 24),
            const Text(
              'اكتمل التسجيل بنجاح!',
              style: TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'تم حفظ بصمة الوجه للموظف برقم: "${_controller.employeeCode}". يمكنه الآن تسجيل الحضور تلقائياً بمجرد النظر للكاميرا.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 16),
            ),
            const SizedBox(height: 36),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.tealAccent.shade700,
                foregroundColor: Colors.white,
                minimumSize: const Size(220, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'العودة للشاشة الرئيسية',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => _controller.resetForm(),
              child: const Text('تسجيل موظف آخر'),
            ),
          ],
        ),
      ),
    );
  }
}
