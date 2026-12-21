import 'package:flutter/material.dart';

import '../../cubit/attendance/attendance_cubit.dart';

class FaceScanFrame extends StatefulWidget {
  const FaceScanFrame({super.key, required this.state});

  final AttendanceState state;

  @override
  State<FaceScanFrame> createState() => _FaceScanFrameState();
}

class _FaceScanFrameState extends State<FaceScanFrame>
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
    final state = widget.state;
    final isRecognized =
        state is AttendanceRecognized || state is AttendanceSubmitting;
    final isScanning = state is AttendanceScanning;
    final isReady = state is AttendanceReady;
    final isFailed = state is AttendanceReady && state.hasScanWarning;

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
            : (isScanning || isReady)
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
