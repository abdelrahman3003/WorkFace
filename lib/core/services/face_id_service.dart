import 'dart:io';
import 'dart:math';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import '../../features/home/models/employee_face.dart';
import '../constants/app_strings.dart';
import '../utils/repo_result.dart';

class FaceIdService {
  static const threshold = 0.62;
  static const duplicateThreshold = 0.52;
  static const enrollmentConsistencyThreshold = 0.72;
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
    _channelsFirst = inputs.isNotEmpty &&
        inputs.first.shape.length == 4 &&
        inputs.first.shape[1] == 3;
    _outputBatchSize = outputs.isNotEmpty && outputs.first.shape.isNotEmpty
        ? outputs.first.shape.first
        : 1;
    debugPrint('FaceIdService input tensors: $inputs');
    debugPrint('FaceIdService output tensors: $outputs');
    _detector ??= FaceDetector(
      options: FaceDetectorOptions(
        performanceMode: FaceDetectorMode.accurate,
        minFaceSize: 0.15,
        enableLandmarks: true,
      ),
    );
    _faces = storedFaces
        .map((f) => EmployeeFace(
              employeeId: f.employeeId,
              employeeUid: f.employeeUid,
              fingerprintUid: f.fingerprintUid,
              faceId: _normalize(f.faceId),
            ))
        .toList();
  }

  Future<RepoResult<void>> initSafely(List<EmployeeFace> storedFaces) async {
    try {
      await initialize(storedFaces);
      return const RepoResult.success(null);
    } catch (error) {
      return RepoResult.failure(error.toString());
    }
  }

  Future<RepoResult<String?>> recognizeEmployeeId(XFile photo) async {
    try {
      final embedding = await createFaceId(photo);
      return RepoResult.success(match(embedding));
    } on StateError catch (error) {
      return RepoResult.failure(error.message);
    } catch (error) {
      return RepoResult.failure(error.toString());
    }
  }

  Future<List<double>> createFaceId(
    XFile photo, {
    bool isEnrollment = false,
  }) async {
    final file = File(photo.path);
    try {
      final detector = _detector;
      final interpreter = _interpreter;
      if (detector == null || interpreter == null) {
        throw StateError(AppStrings.faceServiceNotInitialized);
      }

      final bytes = await file.readAsBytes();
      final decodedImage = img.decodeImage(bytes);
      if (decodedImage == null) {
        throw StateError(AppStrings.unableToDecodeImage);
      }

      final faces =
          await detector.processImage(InputImage.fromFilePath(file.path));
      debugPrint(
          'FaceIdService image size: ${decodedImage.width}x${decodedImage.height}');
      debugPrint('FaceIdService detected faces: ${faces.length}');
      if (faces.length != 1) {
        throw StateError(faces.isEmpty
            ? AppStrings.noFaceDetected
            : AppStrings.oneFaceRequired);
      }

      final decoded = img.bakeOrientation(decodedImage);
      final detectedFace = faces.single;
      final box = detectedFace.boundingBox;

      _validateFullFaceInsideOval(decoded, detectedFace);

      final boxWidth = box.width;
      final boxHeight = box.height;
      if (boxWidth < 90 || boxHeight < 90 || boxWidth < decoded.width * 0.25) {
        throw StateError(AppStrings.faceTooFar);
      }

      final maxYaw = isEnrollment ? 12.0 : 18.0;
      final maxPitch = isEnrollment ? 12.0 : 16.0;
      final maxRoll = isEnrollment ? 15.0 : 20.0;
      final yaw = detectedFace.headEulerAngleY ?? 0.0;
      final pitch = detectedFace.headEulerAngleX ?? 0.0;
      final roll = detectedFace.headEulerAngleZ ?? 0.0;
      if (yaw.abs() > maxYaw ||
          pitch.abs() > maxPitch ||
          roll.abs() > maxRoll) {
        throw StateError(AppStrings.faceNotCentered);
      }

      final alignedCrop = _extractAlignedSquareFace(decoded, detectedFace);
      final normalizedFace = _validateAndBalanceLighting(alignedCrop);
      final flippedFace = img.flipHorizontal(img.Image.from(normalizedFace));

      final originalEmbedding = _runInference(interpreter, normalizedFace);
      final flippedEmbedding = _runInference(interpreter, flippedFace);
      return averageEmbeddings([originalEmbedding, flippedEmbedding]);
    } finally {
      try {
        if (await file.exists()) {
          await file.delete();
        }
      } catch (_) {}
    }
  }

  List<double> _runInference(Interpreter interpreter, img.Image faceCrop) {
    final Object input = _channelsFirst
        ? [
            List.generate(
              3,
              (channel) => List.generate(
                _size,
                (row) => List.generate(_size, (column) {
                  final pixel = faceCrop.getPixel(column, row);
                  final value = channel == 0
                      ? pixel.r
                      : channel == 1
                          ? pixel.g
                          : pixel.b;
                  return (value - 127.5) / 128.0;
                }),
              ),
            )
          ]
        : [
            List.generate(
              _size,
              (row) => List.generate(_size, (column) {
                final pixel = faceCrop.getPixel(column, row);
                return [
                  (pixel.r - 127.5) / 128.0,
                  (pixel.g - 127.5) / 128.0,
                  (pixel.b - 127.5) / 128.0,
                ];
              }),
            )
          ];

    final output = List.generate(
        _outputBatchSize, (_) => List<double>.filled(_outputSize, 0));
    if (_inputCount > 1) {
      interpreter.runForMultipleInputs([input, input], {0: output});
    } else {
      interpreter.run(input, output);
    }
    return _normalize(output.first);
  }

  void _validateFullFaceInsideOval(img.Image decoded, Face detectedFace) {
    final box = detectedFace.boundingBox;
    const edgeMargin = 12.0;

    if (box.left < edgeMargin ||
        box.top < edgeMargin ||
        box.right > decoded.width - edgeMargin ||
        box.bottom > decoded.height - edgeMargin) {
      throw StateError(AppStrings.placeFullFaceInsideCircle);
    }

    final aspectRatio = box.width / box.height;
    if (aspectRatio < 0.55 || aspectRatio > 1.35) {
      throw StateError(AppStrings.placeFullFaceInsideCircle);
    }

    if (box.width > decoded.width * 0.72) {
      throw StateError(AppStrings.placeFullFaceInsideCircle);
    }

    final requiredLandmarks = [
      detectedFace.landmarks[FaceLandmarkType.leftEye],
      detectedFace.landmarks[FaceLandmarkType.rightEye],
      detectedFace.landmarks[FaceLandmarkType.noseBase],
      detectedFace.landmarks[FaceLandmarkType.bottomMouth],
      detectedFace.landmarks[FaceLandmarkType.leftMouth],
      detectedFace.landmarks[FaceLandmarkType.rightMouth],
    ];
    if (requiredLandmarks.any((landmark) => landmark == null)) {
      throw StateError(AppStrings.placeFullFaceInsideCircle);
    }

    bool isInsideOval(double x, double y) {
      final dx = (x / decoded.width - 0.5) / 0.38;
      final dy = (y / decoded.height - 0.5) / 0.42;
      return (dx * dx + dy * dy) <= 1.0;
    }

    final boundaryPoints = [
      (box.center.dx, box.center.dy),
      (box.center.dx, box.top),
      (box.center.dx, box.bottom),
      (box.left, box.center.dy),
      (box.right, box.center.dy),
    ];

    for (final point in boundaryPoints) {
      if (!isInsideOval(point.$1, point.$2)) {
        throw StateError(AppStrings.placeFullFaceInsideCircle);
      }
    }

    for (final landmark in requiredLandmarks) {
      final pos = landmark!.position;
      if (!isInsideOval(pos.x.toDouble(), pos.y.toDouble())) {
        throw StateError(AppStrings.placeFullFaceInsideCircle);
      }
    }
  }

  img.Image _extractAlignedSquareFace(img.Image decoded, Face detectedFace) {
    final box = detectedFace.boundingBox;
    final centerX = box.center.dx;
    final centerY = box.center.dy;
    final side = max(box.width, box.height) * 1.10;

    // Compute eye-level tilt angle if both eye landmarks are available
    double rollDegrees = 0.0;
    final leftEye = detectedFace.landmarks[FaceLandmarkType.leftEye];
    final rightEye = detectedFace.landmarks[FaceLandmarkType.rightEye];
    if (leftEye != null && rightEye != null) {
      final dx = (rightEye.position.x - leftEye.position.x).toDouble();
      final dy = (rightEye.position.y - leftEye.position.y).toDouble();
      if (dx.abs() > 1.0) {
        // In screen coordinates (y down), ensure left-to-right ordering
        rollDegrees = atan2(dy, dx) * 180.0 / pi;
        if (rollDegrees > 90) rollDegrees -= 180;
        if (rollDegrees < -90) rollDegrees += 180;
      }
    }

    if (rollDegrees.abs() > 3.0 && rollDegrees.abs() <= 25.0) {
      // Crop a slightly larger square region first, rotate to level eyes, then crop tightly
      final paddedSide = side * 1.35;
      final padLeft =
          (centerX - paddedSide / 2).clamp(0.0, decoded.width - 1.0).toInt();
      final padTop =
          (centerY - paddedSide / 2).clamp(0.0, decoded.height - 1.0).toInt();
      final padW =
          paddedSide.clamp(1.0, decoded.width - padLeft.toDouble()).toInt();
      final padH =
          paddedSide.clamp(1.0, decoded.height - padTop.toDouble()).toInt();

      final region = img.copyCrop(
        decoded,
        x: padLeft,
        y: padTop,
        width: padW,
        height: padH,
      );
      final rotated = img.copyRotate(region, angle: -rollDegrees);
      final cropSide = min(side, min(rotated.width, rotated.height).toDouble())
          .toInt()
          .clamp(1, min(rotated.width, rotated.height))
          .toInt();
      final cx = (rotated.width - cropSide) ~/ 2;
      final cy = (rotated.height - cropSide) ~/ 2;

      return img.copyResize(
        img.copyCrop(rotated, x: cx, y: cy, width: cropSide, height: cropSide),
        width: _size,
        height: _size,
      );
    }

    final sqLeft = (centerX - side / 2).clamp(0.0, decoded.width - 1.0).toInt();
    final sqTop = (centerY - side / 2).clamp(0.0, decoded.height - 1.0).toInt();
    final maxSide = min(
      side,
      min(decoded.width - sqLeft.toDouble(), decoded.height - sqTop.toDouble()),
    ).toInt().clamp(1, min(decoded.width, decoded.height)).toInt();

    return img.copyResize(
      img.copyCrop(decoded,
          x: sqLeft, y: sqTop, width: maxSide, height: maxSide),
      width: _size,
      height: _size,
    );
  }

  img.Image _validateAndBalanceLighting(img.Image faceCrop) {
    double totalLuma = 0.0;
    const pixelCount = _size * _size;
    for (var y = 0; y < _size; y++) {
      for (var x = 0; x < _size; x++) {
        final p = faceCrop.getPixel(x, y);
        totalLuma += 0.299 * p.r + 0.587 * p.g + 0.114 * p.b;
      }
    }
    final meanLuma = totalLuma / pixelCount;
    if (meanLuma < 42.0) {
      throw StateError(AppStrings.lightingTooDark);
    }
    if (meanLuma > 235.0) {
      throw StateError(AppStrings.lightingTooBright);
    }

    // Apply gentle brightness scaling only when outside comfortable range [90, 185]
    if (meanLuma >= 90.0 && meanLuma <= 185.0) {
      return faceCrop;
    }

    final targetLuma = meanLuma < 90.0 ? 105.0 : 170.0;
    final scale = (targetLuma / meanLuma).clamp(0.75, 1.45);
    final adjusted = img.Image.from(faceCrop);
    for (var y = 0; y < _size; y++) {
      for (var x = 0; x < _size; x++) {
        final p = adjusted.getPixel(x, y);
        p.r = (p.r * scale).clamp(0, 255).toInt();
        p.g = (p.g * scale).clamp(0, 255).toInt();
        p.b = (p.b * scale).clamp(0, 255).toInt();
      }
    }
    return adjusted;
  }

  String? match(List<double> faceId, {double? minThreshold}) {
    final activeThreshold = minThreshold ?? threshold;
    final normalizedQuery = _normalize(faceId);
    EmployeeFace? bestMatch;
    var bestScore = 0.0;
    for (final face in _faces) {
      final score = cosineSimilarity(normalizedQuery, face.faceId);
      if (score > bestScore) {
        bestScore = score;
        bestMatch = face;
      }
    }
    debugPrint(
        'FaceIdService best match: ${bestMatch?.employeeId} score=$bestScore (threshold=$activeThreshold)');
    if (bestScore < activeThreshold) return null;
    return bestMatch?.employeeId;
  }

  List<double> averageEmbeddings(List<List<double>> embeddings) {
    if (embeddings.isEmpty) return const [];
    final length = embeddings.first.length;
    final sum = List<double>.filled(length, 0.0);
    for (final emb in embeddings) {
      final normEmb = _normalize(emb);
      if (normEmb.length != length) continue;
      for (var i = 0; i < length; i++) {
        sum[i] += normEmb[i];
      }
    }
    return _normalize(sum);
  }

  double cosineSimilarity(List<double> a, List<double> b) {
    if (a.length != b.length || a.isEmpty) return 0.0;
    var dot = 0.0;
    var normA = 0.0;
    var normB = 0.0;
    for (var i = 0; i < a.length; i++) {
      dot += a[i] * b[i];
      normA += a[i] * a[i];
      normB += b[i] * b[i];
    }
    final denom = sqrt(normA) * sqrt(normB);
    return denom == 0.0 ? 0.0 : dot / denom;
  }

  List<double> _normalize(List<double> values) {
    final norm =
        sqrt(values.fold<double>(0, (sum, value) => sum + value * value));
    return norm == 0 ? values : values.map((value) => value / norm).toList();
  }

  Future<void> dispose() async {
    await _detector?.close();
    _interpreter?.close();
    _detector = null;
    _interpreter = null;
  }
}
