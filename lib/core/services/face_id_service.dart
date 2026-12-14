import 'dart:io';
import 'dart:math';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import '../constants/app_strings.dart';
import '../../features/home/models/employee_face.dart';

class FaceIdService {
  static const threshold = 0.6;
  static const _size = 112;
  static const _outputSize = 128;

  Interpreter? _interpreter;
  FaceDetector? _detector;
  List<EmployeeFace> _faces = [];
  bool _channelsFirst = false;
  int _inputCount = 1;
  int _outputBatchSize = 1;

  Future<void> initialize(List<EmployeeFace> storedFaces) async {
    _interpreter ??= await Interpreter.fromAsset('assets/mobilefacenet.tflite');
    final inputs = _interpreter!.getInputTensors();
    final outputs = _interpreter!.getOutputTensors();
    _inputCount = inputs.length;
    _channelsFirst = inputs.isNotEmpty && inputs.first.shape.length == 4 && inputs.first.shape[1] == 3;
    _outputBatchSize = outputs.isNotEmpty && outputs.first.shape.isNotEmpty ? outputs.first.shape.first : 1;
    debugPrint('FaceIdService input tensors: $inputs');
    debugPrint('FaceIdService output tensors: $outputs');
    _detector ??= FaceDetector(
      options: FaceDetectorOptions(
        performanceMode: FaceDetectorMode.accurate,
        minFaceSize: 0.1,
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
        throw StateError(AppStrings.faceServiceNotInitialized);
      }
      final decodedImage = img.decodeImage(await file.readAsBytes());
      if (decodedImage == null) {
        throw StateError('Unable to decode camera image.');
      }
      final faces = await detector.processImage(InputImage.fromFilePath(file.path));
      debugPrint('FaceIdService image size: ${decodedImage.width}x${decodedImage.height}');
      debugPrint('FaceIdService detected faces: ${faces.length}');
      if (faces.length != 1) {
        throw StateError(faces.isEmpty
            ? AppStrings.noFaceDetected
            : AppStrings.oneFaceRequired);
      }
      final decoded = img.bakeOrientation(decodedImage);
      final box = faces.single.boundingBox;
      debugPrint('FaceIdService face bounds: $box');
      final scaleX = decoded.width / max(decoded.width, box.right.ceil());
      final scaleY = decoded.height / max(decoded.height, box.bottom.ceil());
      final left = box.left * scaleX;
      final top = box.top * scaleY;
      final right = box.right * scaleX;
      final bottom = box.bottom * scaleY;
      final x = left.clamp(0.0, decoded.width - 1.0).toInt();
      final y = top.clamp(0.0, decoded.height - 1.0).toInt();
      final width = (right - left).clamp(1.0, decoded.width - x.toDouble()).toInt();
      final height = (bottom - top).clamp(1.0, decoded.height - y.toDouble()).toInt();
      debugPrint('FaceIdService crop: x=$x y=$y width=$width height=$height');
      final face = img.copyResize(
        img.copyCrop(decoded, x: x, y: y, width: width, height: height),
        width: _size,
        height: _size,
      );
      final Object input = _channelsFirst
          ? [
              List.generate(3, (channel) => List.generate(_size, (row) => List.generate(_size, (column) {
                    final pixel = face.getPixel(column, row);
                    final value = channel == 0 ? pixel.r : channel == 1 ? pixel.g : pixel.b;
                    return (value - 127.5) / 128.0;
                  })))
            ]
          : [
              List.generate(_size, (row) => List.generate(_size, (column) {
                    final pixel = face.getPixel(column, row);
                    return [(pixel.r - 127.5) / 128.0, (pixel.g - 127.5) / 128.0, (pixel.b - 127.5) / 128.0];
                  }))
            ];
      final output = List.generate(_outputBatchSize, (_) => List<double>.filled(_outputSize, 0));
      if (_inputCount > 1) {
        interpreter.runForMultipleInputs([input, input], {0: output});
      } else {
        interpreter.run(input, output);
      }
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
