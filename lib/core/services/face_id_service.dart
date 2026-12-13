import 'dart:io';
import 'dart:math';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import '../../features/home/models/employee_face.dart';

class FaceIdService {
  static const threshold = 0.6;
  static const _size = 112;
  static const _outputSize = 128;

  Interpreter? _interpreter;
  FaceDetector? _detector;
  List<EmployeeFace> _faces = [];

  Future<void> initialize(List<EmployeeFace> storedFaces) async {
    _interpreter ??= await Interpreter.fromAsset('assets/mobilefacenet.tflite');
    _detector ??= FaceDetector(
      options: FaceDetectorOptions(
        performanceMode: FaceDetectorMode.fast,
        minFaceSize: 0.2,
      ),
    );
    _faces = storedFaces;
  }

  Future<List<double>> createFaceId(XFile photo) async {
    final file = File(photo.path);
    try {
      final detector = _detector;
      final interpreter = _interpreter;
      if (detector == null || interpreter == null) {
        throw StateError('Face ID service is not initialized.');
      }
      final faces =
          await detector.processImage(InputImage.fromFilePath(file.path));
      if (faces.length != 1) {
        throw StateError(faces.isEmpty
            ? 'No face detected.'
            : 'Only one face must be visible.');
      }
      final decoded =
          img.bakeOrientation(img.decodeImage(await file.readAsBytes())!);
      final box = faces.single.boundingBox;
      final x = box.left.clamp(0, decoded.width - 1).toInt();
      final y = box.top.clamp(0, decoded.height - 1).toInt();
      final width = min(box.width.toInt(), decoded.width - x);
      final height = min(box.height.toInt(), decoded.height - y);
      final face = img.copyResize(
        img.copyCrop(decoded, x: x, y: y, width: width, height: height),
        width: _size,
        height: _size,
      );
      final input = [
        List.generate(
            _size,
            (row) => List.generate(_size, (column) {
                  final pixel = face.getPixel(column, row);
                  return [
                    (pixel.r - 127.5) / 128,
                    (pixel.g - 127.5) / 128,
                    (pixel.b - 127.5) / 128
                  ];
                }))
      ];
      final output = [List<double>.filled(_outputSize, 0)];
      interpreter.run(input, output);
      return _normalize(output.first);
    } finally {
      await file.delete().catchError((_) {});
    }
  }

  String? match(List<double> faceId) {
    EmployeeFace? match;
    var best = 0.0;
    for (final face in _faces) {
      final score = _cosine(faceId, face.faceId);
      if (score > best) {
        best = score;
        match = face;
      }
    }
    if (best < threshold) return null;
    debugPrint(
        'Face ID matched employee ${match?.employeeId} with score $best');
    return match?.employeeId;
  }

  List<double> _normalize(List<double> values) {
    final norm =
        sqrt(values.fold<double>(0, (sum, value) => sum + value * value));
    return norm == 0 ? values : values.map((value) => value / norm).toList();
  }

  double _cosine(List<double> a, List<double> b) {
    if (a.length != b.length) return 0;
    var result = 0.0;
    for (var i = 0; i < a.length; i++) {
      result += a[i] * b[i];
    }
    return result;
  }

  Future<void> dispose() async {
    await _detector?.close();
    _interpreter?.close();
    _detector = null;
    _interpreter = null;
  }
}
