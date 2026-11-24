import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/employee_model.dart';
import '../services/database_service.dart';
import '../services/face_service.dart';

enum EnrollmentStep { inputForm, capturing, completed, duplicateFaceError }

class EnrollmentController extends ChangeNotifier {
  final FaceService _faceService;

  EnrollmentController({FaceService? faceService})
      : _faceService = faceService ?? FaceService();

  CameraController? _cameraController;
  CameraController? get cameraController => _cameraController;

  EnrollmentStep _currentStep = EnrollmentStep.inputForm;
  EnrollmentStep get currentStep => _currentStep;

  String _employeeCode = '';
  String get employeeCode => _employeeCode;

  Employee? _duplicateEmployee;
  Employee? get duplicateEmployee => _duplicateEmployee;

  String _statusInstruction = 'اضبط وجهك داخل الإطار ليتم الالتقاط تلقائياً';
  String get statusInstruction => _statusInstruction;

  bool _isProcessing = false;
  bool get isProcessing => _isProcessing;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  Timer? _autoCaptureTimer;

  Future<void> initCamera(List<CameraDescription> cameras) async {
    if (cameras.isEmpty) {
      _errorMessage = 'لا توجد كاميرا متوفرة في الجهاز';
      debugPrint('🔴 EnrollmentController: No cameras available.');
      notifyListeners();
      return;
    }

    try {
      if (!_faceService.isReady) {
        debugPrint('EnrollmentController: Initializing FaceService...');
        await _faceService.init();
      }

      final frontCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      debugPrint('EnrollmentController: Initializing CameraController (${frontCamera.name})...');
      _cameraController = CameraController(
        frontCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _cameraController!.initialize();

      try {
        await _cameraController!.lockCaptureOrientation(DeviceOrientation.portraitUp);
      } catch (e) {
        debugPrint('EnrollmentController: Warning locking capture orientation: $e');
      }

      debugPrint('EnrollmentController: Camera initialized successfully.');
      notifyListeners();
    } catch (e, st) {
      debugPrint('🔴 EnrollmentController.initCamera error: $e\n$st');
      _errorMessage = 'تعذر تشغيل الكاميرا: $e';
      notifyListeners();
    }
  }

  void setEmployeeCode(String code) {
    _employeeCode = code.trim();
    _currentStep = EnrollmentStep.capturing;
    _errorMessage = null;
    _statusInstruction = 'اضبط وجهك داخل الإطار ليتم الالتقاط تلقائياً';
    notifyListeners();

    // Start auto-detection loop to capture face without pressing a button
    _startAutoCapture();
  }

  void _startAutoCapture() {
    _autoCaptureTimer?.cancel();
    _autoCaptureTimer = Timer.periodic(
      const Duration(milliseconds: 1000),
      (_) => _onAutoCaptureTick(),
    );
  }

  void _stopAutoCapture() {
    _autoCaptureTimer?.cancel();
    _autoCaptureTimer = null;
  }

  Future<void> _onAutoCaptureTick() async {
    if (_isProcessing || _currentStep != EnrollmentStep.capturing) return;
    if (_cameraController == null || !_cameraController!.value.isInitialized) return;

    _isProcessing = true;
    XFile? shot;
    try {
      shot = await _cameraController!.takePicture();
      final result = await _faceService.extractFaceEmbedding(
        shot.path,
        deleteSourceFile: true,
      );
      shot = null;

      // If no face found or multiple faces, keep waiting silently
      if (!result.isSuccess || result.embedding == null) {
        _isProcessing = false;
        notifyListeners();
        return;
      }

      final embedding = result.embedding!;

      // Check if this face already belongs to an existing employee
      final existingMatch = _faceService.match(embedding);
      if (existingMatch != null) {
        _stopAutoCapture();
        _duplicateEmployee = existingMatch.employee;
        _currentStep = EnrollmentStep.duplicateFaceError;
        _isProcessing = false;
        debugPrint(
          'EnrollmentController: Duplicate face detected for employee ${existingMatch.employee.code}',
        );
        notifyListeners();
        return;
      }

      // Face is unique and valid! Save new employee
      _stopAutoCapture();
      final newEmployee = Employee(
        code: _employeeCode,
        name: 'موظف $_employeeCode',
        embedding: embedding,
      );

      debugPrint('EnrollmentController: Auto-detected face, saving ${newEmployee.code}...');
      await DatabaseService.instance.saveEmployee(newEmployee);
      await _faceService.reloadEmployees();

      _currentStep = EnrollmentStep.completed;
      _statusInstruction = 'تم تسجيل الموظف برقم $_employeeCode بنجاح!';
      _isProcessing = false;
      notifyListeners();
    } catch (e, st) {
      debugPrint('🔴 EnrollmentController _onAutoCaptureTick error: $e\n$st');
    } finally {
      if (shot != null) {
        File(shot.path).delete().ignore();
      }
      if (_currentStep == EnrollmentStep.capturing) {
        _isProcessing = false;
      }
    }
  }

  void retryCapture() {
    _duplicateEmployee = null;
    _currentStep = EnrollmentStep.capturing;
    _errorMessage = null;
    _statusInstruction = 'اضبط وجهك داخل الإطار ليتم الالتقاط تلقائياً';
    notifyListeners();
    _startAutoCapture();
  }

  Future<bool> isEmployeeCodeExists(String code) async {
    final emp = await DatabaseService.instance.getEmployee(code.trim());
    return emp != null;
  }

  void resetForm() {
    _stopAutoCapture();
    _currentStep = EnrollmentStep.inputForm;
    _errorMessage = null;
    _employeeCode = '';
    _duplicateEmployee = null;
    _statusInstruction = 'اضبط وجهك داخل الإطار واضغط التقاط';
    notifyListeners();
  }

  @override
  void dispose() {
    _stopAutoCapture();
    _cameraController?.dispose();
    super.dispose();
  }
}
