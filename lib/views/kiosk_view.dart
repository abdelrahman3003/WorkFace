import 'package:camera/camera.dart';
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
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          tooltip: 'العودة للرئيسية',
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'تسجيل الحضور والانصراف',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final cam = _controller.cameraController;
            final isCameraReady =
                _controller.isReady && cam != null && cam.value.isInitialized;

            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 500),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Camera viewfinder
                      AspectRatio(
                        aspectRatio: 3 / 4,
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
                                  : Container(
                                      color: const Color(0xFF1E1E1E),
                                      child: const Center(
                                        child: CircularProgressIndicator(
                                          color: Colors.tealAccent,
                                        ),
                                      ),
                                    ),
                            ),

                            // Oval face guide overlay with glowing border
                            Container(
                              width: 220,
                              height: 280,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(110),
                                border: Border.all(
                                  color: _controller.isBusy
                                      ? Colors.tealAccent
                                      : Colors.tealAccent.withOpacity(0.5),
                                  width: _controller.isBusy ? 3.5 : 2.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Status feedback message card
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E1E1E),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _controller.statusColor.withOpacity(0.4),
                          ),
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child: Text(
                            _controller.statusMessage,
                            key: ValueKey<String>(_controller.statusMessage),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _controller.statusColor,
                              fontSize: 20,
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
