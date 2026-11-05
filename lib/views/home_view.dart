import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../services/database_service.dart';
import '../services/sync_service.dart';
import 'enrollment_view.dart';
import 'kiosk_view.dart';

class HomeView extends StatefulWidget {
  final List<CameraDescription> cameras;

  const HomeView({
    super.key,
    required this.cameras,
  });

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  final SyncService _syncService = SyncService();
  int _employeeCount = 0;
  bool _isLoading = true;
  bool _isSyncing = false;

  @override
  void initState() {
    super.initState();
    _refreshEmployeeCount();
  }

  Future<void> _refreshEmployeeCount() async {
    setState(() => _isLoading = true);
    final employees = await DatabaseService.instance.allEmployees();
    if (mounted) {
      setState(() {
        _employeeCount = employees.length;
        _isLoading = false;
      });
    }
  }

  Future<void> _manualSync() async {
    setState(() => _isSyncing = true);
    final success = await _syncService.syncNow();
    if (mounted) {
      setState(() => _isSyncing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success ? 'تمت مزامنة البصمات بنجاح' : 'تعذرت المزامنة، يرجى مراجعة الاتصال بالإنترنت',
            textAlign: TextAlign.right,
          ),
          backgroundColor: success ? Colors.green : Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _navigateToAttend() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => KioskView(cameras: widget.cameras),
      ),
    );
    _refreshEmployeeCount();
  }

  Future<void> _navigateToEnrollment() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EnrollmentView(cameras: widget.cameras),
      ),
    );
    _refreshEmployeeCount();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // App Icon & Branding
                  const Icon(
                    Icons.face_retouching_natural_rounded,
                    size: 80,
                    color: Colors.tealAccent,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'نظام تسجيل الحضور بالوجه',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'تسجيل الحضور والانصراف السريع للموظفين',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white60,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 48),

                  // 1. Primary Big Button: Attend / Check-Out Employee
                  ElevatedButton(
                    onPressed: _navigateToAttend,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.tealAccent.shade700,
                      foregroundColor: Colors.white,
                      elevation: 4,
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.camera_front_rounded, size: 30),
                        SizedBox(width: 14),
                        Text(
                          'تسجيل الحضور والانصراف',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 2. Small text link below: Register for the first time
                  Center(
                    child: TextButton.icon(
                      onPressed: _navigateToEnrollment,
                      icon: const Icon(
                        Icons.person_add_alt_outlined,
                        size: 18,
                        color: Colors.tealAccent,
                      ),
                      label: const Text(
                        'تسجيل موظف جديد لأول مرة',
                        style: TextStyle(
                          color: Colors.tealAccent,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 48),

                  // Footer Status Card (Employee count & Cloud sync)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E1E1E),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          tooltip: 'مزامنة السجلات الآن',
                          icon: _isSyncing
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.tealAccent,
                                  ),
                                )
                              : const Icon(Icons.cloud_sync_outlined, color: Colors.tealAccent),
                          onPressed: _isSyncing ? null : _manualSync,
                        ),
                        Row(
                          children: [
                            Text(
                              _isLoading ? '...' : '$_employeeCount',
                              style: const TextStyle(
                                color: Colors.tealAccent,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'إجمالي الموظفين المسجلين:',
                              style: TextStyle(color: Colors.white70, fontSize: 14),
                            ),
                          ],
                        ),
                      ],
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
