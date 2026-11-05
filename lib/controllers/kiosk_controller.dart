import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/employee_model.dart';
import '../services/database_service.dart';
import '../services/face_service.dart';
import '../services/sync_service.dart';

class KioskController extends ChangeNotifier {
  final FaceService _faceService;
  final SyncService _syncService;

  KioskController({
    FaceService? faceService,
    SyncService? syncService,
  })  : _faceService = faceService ?? FaceService(),
        _syncService = syncService ?? SyncService();

  CameraController? _cameraController;
  CameraController? get cameraController => _cameraController;

  Timer? _autoDetectLoop;
  Timer? _statusResetTimer;

  bool _isReady = false;
  bool get isReady => _isReady;

  bool _isBusy = false;
  bool get isBusy => _isBusy;

  bool _isAutoDetecting = true;
  bool get isAutoDetecting => _isAutoDetecting;

  String? _lastPunchType;
  String? get lastPunchType => _lastPunchType;

  String _statusMessage = 'جاري تشغيل الكاميرا...';
  String get statusMessage => _statusMessage;

  Color _statusColor = Colors.white;
  Color get statusColor => _statusColor;

  bool get hasEmployees => _faceService.hasEmployees;

  Future<void> initialize(List<CameraDescription> cameras) async {
    if (cameras.isEmpty) {
      debugPrint('🔴 KioskController: No cameras available.');
      _setStatus('لا توجد كاميرا متصلة بالجهاز', Colors.redAccent, autoReset: false);
      return;
    }

    try {
      debugPrint('KioskController: Initializing Database & FaceService...');
      await DatabaseService.instance.database;
      await _faceService.init();

      final camera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      debugPrint('KioskController: Initializing CameraController (${camera.name})...');
      _cameraController = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _cameraController!.initialize();

      // Lock orientation to portrait to prevent display race conditions
      try {
        await _cameraController!.lockCaptureOrientation(DeviceOrientation.portraitUp);
      } catch (e) {
        debugPrint('KioskController: Warning locking capture orientation: $e');
      }

      _syncService.start();

      _isReady = true;
      _updateDefaultPrompt();
      notifyListeners();

      // Auto-detection runs automatically for users
      startAutoDetection();
    } catch (e, st) {
      debugPrint('🔴 KioskController.initialize error: $e\n$st');
      _setStatus('خطأ في تشغيل النظام: $e', Colors.redAccent, autoReset: false);
    }
  }

  void toggleAutoDetection() {
    if (_isAutoDetecting) {
      stopAutoDetection();
    } else {
      startAutoDetection();
    }
  }

  void startAutoDetection() {
    _autoDetectLoop?.cancel();
    _isAutoDetecting = true;
    _updateDefaultPrompt();
    notifyListeners();
    _autoDetectLoop = Timer.periodic(
      const Duration(milliseconds: 1200),
      (_) => _onAutoDetectTick(),
    );
  }

  void stopAutoDetection() {
    _autoDetectLoop?.cancel();
    _autoDetectLoop = null;
    _isAutoDetecting = false;
    _updateDefaultPrompt();
    notifyListeners();
  }

  void _updateDefaultPrompt() {
    if (!_faceService.hasEmployees) {
      _statusMessage = 'لا يوجد موظفون مسجلون';
      _statusColor = Colors.white70;
    } else {
      _statusMessage = 'انظر إلى الكاميرا لتسجيل البصمة';
      _statusColor = Colors.white70;
    }
    _lastPunchType = null;
  }

  /// Explicit punch if user taps screen
  Future<void> punchAttendance() async {
    if (!_isReady || _isBusy) return;
    if (!_faceService.hasEmployees) {
      _setStatus('لا يوجد موظفون مسجلون', Colors.orangeAccent);
      return;
    }
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }

    _isBusy = true;
    notifyListeners();

    XFile? shot;
    try {
      shot = await _cameraController!.takePicture();
      final result = await _faceService.extractFaceEmbedding(
        shot.path,
        deleteSourceFile: true,
      );
      shot = null;

      if (!result.isSuccess || result.embedding == null) {
        _setStatus(
          result.errorMessage ?? 'لم يتم العثور على وجه واضح',
          Colors.redAccent,
        );
        return;
      }

      final embedding = result.embedding!;
      final matchResult = _faceService.match(embedding);

      if (matchResult == null) {
        _setStatus('الوجه غير مسجل', Colors.redAccent);
        return;
      }

      final employee = matchResult.employee;
      final punchResult = await DatabaseService.instance.punchDetailed(
        employee.code,
        matchResult.score,
      );

      if (punchResult.isSuppressed) {
        _setStatus(
          'أهلاً ${employee.name}\nتم تسجيل بصمتك مؤخراً',
          Colors.orangeAccent,
        );
      } else {
        final now = TimeOfDay.now();
        final timeStr =
            '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
        _lastPunchType = punchResult.type;

        if (punchResult.isCheckIn) {
          _setStatus(
            'أهلاً ${employee.name} ✓\nتم تسجيل الحضور ($timeStr)',
            Colors.greenAccent,
          );
        } else {
          _setStatus(
            'مع السلامة ${employee.name} 👋\nتم تسجيل الانصراف ($timeStr)',
            Colors.amberAccent,
          );
        }
      }
    } catch (e, st) {
      debugPrint('🔴 KioskController.punchAttendance error: $e\n$st');
    } finally {
      if (shot != null) {
        File(shot.path).delete().ignore();
      }
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Automatically triggered tick: detects face automatically hands-free
  Future<void> _onAutoDetectTick() async {
    if (!_isReady || _isBusy || !_faceService.hasEmployees || !_isAutoDetecting) return;
    if (_cameraController == null || !_cameraController!.value.isInitialized) return;

    _isBusy = true;
    XFile? shot;
    try {
      shot = await _cameraController!.takePicture();
      final result = await _faceService.extractFaceEmbedding(
        shot.path,
        deleteSourceFile: true,
      );
      shot = null;

      if (!result.isSuccess || result.embedding == null) {
        _isBusy = false;
        return;
      }

      final embedding = result.embedding!;
      final matchResult = _faceService.match(embedding);

      if (matchResult == null) {
        _setStatus('الوجه غير مسجل', Colors.redAccent);
        await Future.delayed(const Duration(seconds: 3));
        return;
      }

      final employee = matchResult.employee;
      final punchResult = await DatabaseService.instance.punchDetailed(
        employee.code,
        matchResult.score,
      );

      if (punchResult.isSuppressed) {
        _setStatus(
          'أهلاً ${employee.name}\nتم تسجيل بصمتك مؤخراً',
          Colors.orangeAccent,
        );
        await Future.delayed(const Duration(seconds: 3));
      } else {
        final now = TimeOfDay.now();
        final timeStr =
            '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
        _lastPunchType = punchResult.type;

        if (punchResult.isCheckIn) {
          _setStatus(
            'أهلاً ${employee.name} ✓\nتم تسجيل الحضور ($timeStr)',
            Colors.greenAccent,
          );
        } else {
          _setStatus(
            'مع السلامة ${employee.name} 👋\nتم تسجيل الانصراف ($timeStr)',
            Colors.amberAccent,
          );
        }
        await Future.delayed(const Duration(seconds: 4));
      }
    } catch (e, st) {
      debugPrint('🔴 KioskController _onAutoDetectTick error: $e\n$st');
    } finally {
      if (shot != null) {
        File(shot.path).delete().ignore();
      }
      _isBusy = false;
    }
  }

  Future<void> reload() async {
    await _faceService.reloadEmployees();
    _updateDefaultPrompt();
    notifyListeners();
  }

  void _setStatus(String message, Color color, {bool autoReset = true}) {
    _statusMessage = message;
    _statusColor = color;
    notifyListeners();

    _statusResetTimer?.cancel();
    if (autoReset) {
      _statusResetTimer = Timer(const Duration(seconds: 5), () {
        _updateDefaultPrompt();
        notifyListeners();
      });
    }
  }

  @override
  void dispose() {
    stopAutoDetection();
    _statusResetTimer?.cancel();
    _syncService.stop();
    _cameraController?.dispose();
    _faceService.dispose();
    super.dispose();
  }
}
