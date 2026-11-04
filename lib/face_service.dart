import 'dart:io';
import 'dart:math';

import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import 'attendance_db.dart';

class MatchResult {
  final Employee employee;
  final double score;
  MatchResult(this.employee, this.score);
}

class FaceService {
  /// حد التطابق (cosine similarity). جرّبه وظبطه حسب الموديل والإضاءة: 0.5 - 0.7
  static const double threshold = 0.6;
  static const int _inputSize = 112; // MobileFaceNet
  static const int _outputSize = 128; // بدل 192

  late final Interpreter _interpreter;
  late final FaceDetector _detector;
  List<Employee> _cache = [];

  Future<void> init() async {
    _interpreter = await Interpreter.fromAsset('assets/mobilefacenet.tflite');
    _detector = FaceDetector(
      options: FaceDetectorOptions(
        performanceMode: FaceDetectorMode.fast,
        minFaceSize: 0.3,
      ),
    );
    await reloadEmployees();
  }

  Future<void> reloadEmployees() async {
    _cache = await AttendanceDb.instance.allEmployees();
  }

  bool get hasEmployees => _cache.isNotEmpty;

  /// صورة (ملف) → embedding. بترجع null لو مفيش وش واحد واضح.
  Future<List<double>?> embeddingFromFile(String path) async {
    final faces = await _detector.processImage(InputImage.fromFilePath(path));
    if (faces.length != 1) return null;

    var image = img.decodeImage(await File(path).readAsBytes());
    if (image == null) return null;
    image = img.bakeOrientation(image);

    final box = faces.first.boundingBox;
    final x = box.left.clamp(0, image.width - 1).toInt();
    final y = box.top.clamp(0, image.height - 1).toInt();
    final w = min(box.width.toInt(), image.width - x);
    final h = min(box.height.toInt(), image.height - y);
    if (w < 40 || h < 40) return null; // الوش بعيد أوي

    final face = img.copyResize(
      img.copyCrop(image, x: x, y: y, width: w, height: h),
      width: _inputSize,
      height: _inputSize,
    );

    final input = [
      List.generate(
        _inputSize,
        (yy) => List.generate(_inputSize, (xx) {
          final p = face.getPixel(xx, yy);
          return [
            (p.r - 127.5) / 128.0,
            (p.g - 127.5) / 128.0,
            (p.b - 127.5) / 128.0,
          ];
        }),
      )
    ];
    final output = [List<double>.filled(_outputSize, 0.0)];
    _interpreter.run(input, output);
    return _normalize(output[0]);
  }

  /// أقرب موظف للـ embedding، أو null لو تحت الـ threshold.
  MatchResult? match(List<double> emb) {
    MatchResult? best;
    for (final e in _cache) {
      final s = _dot(emb, e.embedding);
      if (best == null || s > best.score) best = MatchResult(e, s);
    }
    return (best != null && best.score >= threshold) ? best : null;
  }

  /// متوسط عدة embeddings (للتسجيل)
  List<double> average(List<List<double>> list) {
    final sum = List<double>.filled(_outputSize, 0);
    for (final e in list) {
      for (var i = 0; i < _outputSize; i++) {
        sum[i] += e[i];
      }
    }
    return _normalize(sum);
  }

  List<double> _normalize(List<double> v) {
    final n = sqrt(v.fold<double>(0, (a, b) => a + b * b));
    return v.map((e) => e / (n == 0 ? 1 : n)).toList();
  }

  double _dot(List<double> a, List<double> b) {
    var s = 0.0;
    for (var i = 0; i < a.length; i++) {
      s += a[i] * b[i];
    }
    return s;
  }

  void dispose() {
    _detector.close();
    _interpreter.close();
  }
}
