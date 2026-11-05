import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import '../models/employee_model.dart';
import '../models/match_result_model.dart';
import 'database_service.dart';

class FaceExtractionResult {
  final List<double>? embedding;
  final String? errorMessage;

  const FaceExtractionResult({this.embedding, this.errorMessage});

  bool get isSuccess => embedding != null;
}

class FaceService {
  /// Match threshold for cosine similarity (typical range: 0.55 - 0.7)
  static const double matchThreshold = 0.6;
  static const int _inputSize = 112; // MobileFaceNet standard input
  static const int _outputSize = 128; // MobileFaceNet standard embedding size

  Interpreter? _interpreter;
  FaceDetector? _detector;
  List<Employee> _employeeCache = [];

  bool _isChannelsFirst = true; // [1, 3, 112, 112]
  int _inputCount = 1;
  int _outputBatchSize = 1;

  bool get isReady => _interpreter != null && _detector != null;
  bool get hasEmployees => _employeeCache.isNotEmpty;

  Future<void> init() async {
    try {
      debugPrint('FaceService: Loading TFLite model assets/mobilefacenet.tflite...');
      _interpreter = await Interpreter.fromAsset('assets/mobilefacenet.tflite');

      // Inspect model tensor signatures
      final inputTensors = _interpreter!.getInputTensors();
      final outputTensors = _interpreter!.getOutputTensors();
      _inputCount = inputTensors.length;

      debugPrint('FaceService: Model loaded successfully.');
      debugPrint('FaceService: Inputs (${inputTensors.length}): $inputTensors');
      debugPrint('FaceService: Outputs (${outputTensors.length}): $outputTensors');

      if (inputTensors.isNotEmpty) {
        final shape = inputTensors.first.shape;
        // Check if NCHW [1, 3, 112, 112] or NHWC [1, 112, 112, 3]
        _isChannelsFirst = shape.length >= 2 && shape[1] == 3;
        debugPrint('FaceService: Input format is ${_isChannelsFirst ? "NCHW [1, 3, 112, 112]" : "NHWC [1, 112, 112, 3]"}');
      }

      if (outputTensors.isNotEmpty) {
        final outShape = outputTensors.first.shape;
        _outputBatchSize = outShape.isNotEmpty ? outShape.first : 1;
        debugPrint('FaceService: Output batch size is $_outputBatchSize');
      }

      _detector = FaceDetector(
        options: FaceDetectorOptions(
          performanceMode: FaceDetectorMode.fast,
          minFaceSize: 0.2,
        ),
      );

      await reloadEmployees();
    } catch (e, st) {
      debugPrint('🔴 FaceService.init error: $e\n$st');
      rethrow;
    }
  }

  Future<void> reloadEmployees() async {
    _employeeCache = await DatabaseService.instance.allEmployees();
    debugPrint('FaceService: Cached ${_employeeCache.length} employees.');
  }

  /// Extracts face embedding from an image file.
  /// Automatically cleans up the file if [deleteSourceFile] is true.
  Future<FaceExtractionResult> extractFaceEmbedding(
    String filePath, {
    bool deleteSourceFile = true,
  }) async {
    final file = File(filePath);
    try {
      if (!await file.exists()) {
        debugPrint('🔴 FaceService: File does not exist at $filePath');
        return const FaceExtractionResult(errorMessage: 'ملف الصورة غير موجود');
      }

      if (_detector == null || _interpreter == null) {
        debugPrint('🔴 FaceService: Detector or Interpreter is null');
        return const FaceExtractionResult(errorMessage: 'محرك التعرف على الوجوه غير مهيأ');
      }

      debugPrint('FaceService: Processing image for face detection with ML Kit...');
      final faces = await _detector!.processImage(InputImage.fromFilePath(filePath));
      debugPrint('FaceService: Detected ${faces.length} face(s).');

      if (faces.isEmpty) {
        return const FaceExtractionResult(
          errorMessage: 'لم يتم العثور على أي وجه في الصورة. يرجى النظر مباشرة للكاميرا.',
        );
      }

      if (faces.length > 1) {
        return const FaceExtractionResult(
          errorMessage: 'تم اكتشاف أكثر من وجه. يرجى وقوف شخص واحد فقط أمام الكاميرا.',
        );
      }

      final bytes = await file.readAsBytes();
      var image = img.decodeImage(bytes);
      if (image == null) {
        debugPrint('🔴 FaceService: Failed to decode image bytes (${bytes.length} bytes)');
        return const FaceExtractionResult(errorMessage: 'تعذر فك ترميز صورة الكاميرا');
      }
      image = img.bakeOrientation(image);

      final box = faces.first.boundingBox;
      final x = box.left.clamp(0, image.width - 1).toInt();
      final y = box.top.clamp(0, image.height - 1).toInt();
      final w = min(box.width.toInt(), image.width - x);
      final h = min(box.height.toInt(), image.height - y);

      if (w < 40 || h < 40) {
        debugPrint('🔴 FaceService: Face bounding box is too small ($w x $h)');
        return const FaceExtractionResult(
          errorMessage: 'الوجه بعيد جداً عن الكاميرا. يرجى الاقتراب قليلاً.',
        );
      }

      final croppedFace = img.copyResize(
        img.copyCrop(image, x: x, y: y, width: w, height: h),
        width: _inputSize,
        height: _inputSize,
      );

      // Format input tensor matching model specification
      final Object inputTensor;
      if (_isChannelsFirst) {
        // [1, 3, 112, 112] (NCHW)
        inputTensor = [
          List.generate(
            3,
            (c) => List.generate(
              _inputSize,
              (yy) => List.generate(
                _inputSize,
                (xx) {
                  final p = croppedFace.getPixel(xx, yy);
                  final val = (c == 0) ? p.r : ((c == 1) ? p.g : p.b);
                  return (val - 127.5) / 128.0;
                },
              ),
            ),
          )
        ];
      } else {
        // [1, 112, 112, 3] (NHWC)
        inputTensor = [
          List.generate(
            _inputSize,
            (yy) => List.generate(
              _inputSize,
              (xx) {
                final p = croppedFace.getPixel(xx, yy);
                return [
                  (p.r - 127.5) / 128.0,
                  (p.g - 127.5) / 128.0,
                  (p.b - 127.5) / 128.0,
                ];
              },
            ),
          )
        ];
      }

      // Execute TFLite Inference
      List<double> rawOutput;
      if (_inputCount > 1) {
        // Siamese multi-input model (img1, img2 -> [2, 128])
        final output = List.generate(
          _outputBatchSize,
          (_) => List<double>.filled(_outputSize, 0.0),
        );
        _interpreter!.runForMultipleInputs([inputTensor, inputTensor], {0: output});
        rawOutput = output[0];
      } else {
        // Single input model
        final output = List.generate(
          _outputBatchSize,
          (_) => List<double>.filled(_outputSize, 0.0),
        );
        _interpreter!.run(inputTensor, output);
        rawOutput = output[0];
      }

      final normalizedEmbedding = _normalize(rawOutput);
      debugPrint('FaceService: Successfully extracted embedding of length ${normalizedEmbedding.length}');
      return FaceExtractionResult(embedding: normalizedEmbedding);
    } catch (e, st) {
      debugPrint('🔴 FaceService.extractFaceEmbedding error: $e\n$st');
      return FaceExtractionResult(errorMessage: 'خطأ أثناء تحليل بصمة الوجه: $e');
    } finally {
      if (deleteSourceFile) {
        file.delete().ignore();
      }
    }
  }

  /// Convenience wrapper returning nullable embedding for backward compatibility
  Future<List<double>?> embeddingFromFile(
    String filePath, {
    bool deleteSourceFile = true,
  }) async {
    final result = await extractFaceEmbedding(filePath, deleteSourceFile: deleteSourceFile);
    return result.embedding;
  }

  /// Finds the closest matching employee whose cosine similarity meets [matchThreshold].
  MatchResult? match(List<double> embedding) {
    MatchResult? bestMatch;
    for (final emp in _employeeCache) {
      final score = _cosineSimilarity(embedding, emp.embedding);
      if (bestMatch == null || score > bestMatch.score) {
        bestMatch = MatchResult(employee: emp, score: score);
      }
    }

    if (bestMatch != null && bestMatch.score >= matchThreshold) {
      debugPrint('FaceService: Match found: ${bestMatch.employee.code} with score: ${bestMatch.score}');
      return bestMatch;
    }
    debugPrint('FaceService: No match found. Best score was: ${bestMatch?.score ?? 0.0} (threshold: $matchThreshold)');
    return null;
  }

  List<double> _normalize(List<double> vector) {
    final norm = sqrt(vector.fold<double>(0, (a, b) => a + b * b));
    if (norm == 0) return vector;
    return vector.map((v) => v / norm).toList();
  }

  double _cosineSimilarity(List<double> a, List<double> b) {
    if (a.length != b.length) return 0.0;
    var dot = 0.0;
    for (var i = 0; i < a.length; i++) {
      dot += a[i] * b[i];
    }
    return dot;
  }

  void dispose() {
    _detector?.close();
    _interpreter?.close();
    _detector = null;
    _interpreter = null;
  }
}
