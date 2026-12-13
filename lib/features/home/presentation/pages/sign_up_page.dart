import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kiosk_attendance/features/auth/presentation/cubit/auth_cubit.dart';

import '../../../../core/services/face_id_service.dart';
import '../../data/data_sources/local_face_data_source.dart';
import '../../models/employee_face.dart';

class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key, required this.cameras});
  final List<CameraDescription> cameras;

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final _employeeId = TextEditingController();
  late final FaceIdService _faceService;
  CameraController? _camera;

  @override
  void initState() {
    super.initState();
    _faceService = FaceIdService();
  }

  @override
  void dispose() {
    _employeeId.dispose();
    _camera?.dispose();
    _faceService.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (_employeeId.text.trim().isEmpty || widget.cameras.isEmpty) return;
    final localFaces = LocalFaceDataSource();
    await _faceService.initialize(await localFaces.readAll());
    final camera = widget.cameras.firstWhere(
      (item) => item.lensDirection == CameraLensDirection.front,
      orElse: () => widget.cameras.first,
    );
    _camera =
        CameraController(camera, ResolutionPreset.medium, enableAudio: false);
    await _camera!.initialize();
    final photo = await _camera!.takePicture();
    final faceId = await _faceService.createFaceId(photo);
    await localFaces.save(
      EmployeeFace(employeeId: _employeeId.text.trim(), faceId: faceId),
    );
    await _camera?.dispose();
    _camera = null;
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state.status == AuthStatus.failure) {
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message ?? 'Registration failed')));
        }
        if (state.status == AuthStatus.success) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Face ID registered')));
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF6F8FA),
        appBar: AppBar(title: const Text('Register Face ID')),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Card(
                  elevation: 0,
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                      side: const BorderSide(color: Color(0xFFE2E8F0))),
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Icon(Icons.badge_outlined,
                            size: 64, color: Color(0xFF0D9488)),
                        const SizedBox(height: 16),
                        const Text('Register Face ID',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F172A))),
                        const SizedBox(height: 8),
                        const Text('Enter the employee ID and capture one face',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Color(0xFF64748B))),
                        const SizedBox(height: 28),
                        TextField(
                            controller: _employeeId,
                            textAlign: TextAlign.center,
                            decoration: const InputDecoration(
                                labelText: 'Employee ID',
                                prefixIcon: Icon(Icons.badge_outlined),
                                filled: true,
                                fillColor: Color(0xFFF1F5F9),
                                border: OutlineInputBorder(
                                    borderSide: BorderSide.none,
                                    borderRadius: BorderRadius.all(
                                        Radius.circular(14))))),
                        const SizedBox(height: 22),
                        ElevatedButton.icon(
                            onPressed: _register,
                            icon: const Icon(Icons.camera_alt_outlined),
                            label: const Text('Capture Face ID',
                                style: TextStyle(fontWeight: FontWeight.bold)),
                            style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0D9488),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14)))),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
