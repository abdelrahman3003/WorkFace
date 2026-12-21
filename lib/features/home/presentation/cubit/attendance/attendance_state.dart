part of 'attendance_cubit.dart';

sealed class AttendanceState extends Equatable {
  const AttendanceState();
}

final class AttendanceInitial extends AttendanceState {
  const AttendanceInitial();

  @override
  List<Object?> get props => [];
}

final class AttendanceLoading extends AttendanceState {
  const AttendanceLoading();

  @override
  List<Object?> get props => [];
}

final class AttendanceReady extends AttendanceState {
  const AttendanceReady({
    required this.camera,
    required this.feedbackMessage,
    required this.hasScanWarning,
  });

  final CameraController camera;
  final String feedbackMessage;
  final bool hasScanWarning;

  @override
  List<Object?> get props => [camera, feedbackMessage, hasScanWarning];
}

final class AttendanceScanning extends AttendanceState {
  const AttendanceScanning({
    required this.camera,
    required this.feedbackMessage,
  });

  final CameraController camera;
  final String feedbackMessage;

  @override
  List<Object?> get props => [camera, feedbackMessage];
}

final class AttendanceRecognized extends AttendanceState {
  const AttendanceRecognized({
    required this.camera,
    required this.resultId,
    required this.employeeName,
    required this.feedbackMessage,
  });

  final CameraController camera;
  final String resultId;
  final String employeeName;
  final String feedbackMessage;

  @override
  List<Object?> get props => [camera, resultId, employeeName, feedbackMessage];
}

final class AttendanceSubmitting extends AttendanceState {
  const AttendanceSubmitting({
    required this.camera,
    required this.resultId,
    required this.employeeName,
  });

  final CameraController camera;
  final String resultId;
  final String employeeName;

  @override
  List<Object?> get props => [camera, resultId, employeeName];
}

final class AttendanceSuccess extends AttendanceState {
  const AttendanceSuccess({
    required this.camera,
    required this.resultId,
    required this.employeeName,
    required this.entryType,
    required this.isOfflineSaved,
    required this.timestamp,
    required this.message,
  });

  final CameraController camera;
  final String resultId;
  final String employeeName;
  final int entryType;
  final bool isOfflineSaved;
  final DateTime timestamp;
  final String message;

  bool get isCheckOut => entryType == 2;

  @override
  List<Object?> get props => [
        camera,
        resultId,
        employeeName,
        entryType,
        isOfflineSaved,
        timestamp,
        message,
      ];
}

final class AttendanceError extends AttendanceState {
  const AttendanceError({
    required this.message,
    required this.isCameraError,
  });

  final String message;
  final bool isCameraError;

  @override
  List<Object?> get props => [message, isCameraError];
}
