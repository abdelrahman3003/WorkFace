import 'package:easy_localization/easy_localization.dart';

class AppStrings {
  const AppStrings._();

  static const deviceId = 'face-kiosk';

  static String get appName => 'app_name'.tr();
  static String get signIn => 'sign_in'.tr();
  static String get signInToContinue => 'sign_in_to_continue'.tr();
  static String get username => 'username'.tr();
  static String get password => 'password'.tr();
  static String get loginFailed => 'login_failed'.tr();
  static String get usernamePasswordRequired => 'username_password_required'.tr();
  static String get tokenMissing => 'token_missing'.tr();
  static String get connectionError => 'connection_error'.tr();

  static String get attendanceKiosk => 'attendance_kiosk'.tr();
  static String get attendanceDescription => 'attendance_description'.tr();
  static String get attendance => 'attendance'.tr();
  static String get registerFaceId => 'register_face_id'.tr();
  static String get attendanceScanInstruction => 'attendance_scan_instruction'.tr();
  static String get cameraUnavailable => 'camera_unavailable'.tr();
  static String get faceInitializationFailed => 'face_initialization_failed'.tr();
  static String get cameraInitializationFailed => 'camera_initialization_failed'.tr();
  static String get faceNotRecognized => 'face_not_recognized'.tr();
  static String get attendanceSuccess => 'attendance_success'.tr();
  static String get checkInSuccess => 'check_in_success'.tr();
  static String get checkOutSuccess => 'check_out_success'.tr();
  static String get checkInTitle => 'check_in_title'.tr();
  static String get checkOutTitle => 'check_out_title'.tr();
  static String get outsideAttendanceHours => 'outside_attendance_hours'.tr();
  static String get noOpenCheckInFound => 'no_open_check_in_found'.tr();
  static String get missingEmployeeUid => 'missing_employee_uid'.tr();
  static String get recordingAttendance => 'recording_attendance'.tr();
  static String get success => 'success'.tr();
  static String get failed => 'failed'.tr();
  static String get ok => 'ok'.tr();
  static String get back => 'back'.tr();
  static String get anotherEmployee => 'another_employee'.tr();

  static String get enterEmployeeId => 'enter_employee_id'.tr();
  static String get employeeId => 'employee_id'.tr();
  static String get employeesList => 'employees_list'.tr();
  static String get noEmployeesFound => 'no_employees_found'.tr();
  static String get employeeNotFound => 'employee_not_found'.tr();
  static String get employeeAlreadyHasFaceId => 'employee_already_has_face_id'.tr();
  static String get continueText => 'continue_text'.tr();
  static String get captureFaceId => 'capture_face_id'.tr();
  static String get faceIdRegistered => 'face_id_registered'.tr();
  static String get faceAlreadyRegistered => 'face_already_registered'.tr();
  static String get invalidEmployeeId => 'invalid_employee_id'.tr();
  static String get registrationComplete => 'registration_complete'.tr();
  static String get faceRegistrationSuccessTitle => 'face_registration_success_title'.tr();
  static String get faceRegistrationSuccessMessage => 'face_registration_success_message'.tr();
  static String get checkIn => 'check_in'.tr();
  static String get goToAttendance => 'go_to_attendance'.tr();
  static String get registrationFailed => 'registration_failed'.tr();
  static String get saving => 'saving'.tr();

  static String get faceServiceNotInitialized => 'face_service_not_initialized'.tr();
  static String get noFaceDetected => 'no_face_detected'.tr();
  static String get oneFaceRequired => 'one_face_required'.tr();
  static String get unableToDecodeImage => 'unable_to_decode_image'.tr();
  static String get switchLanguage => 'switch_language'.tr();
  static String get dateLabel => 'date_label'.tr();
  static String get timeLabel => 'time_label'.tr();
  static String get scanningFace => 'scanning_face'.tr();
  static String get faceRecognized => 'face_recognized'.tr();
  static String get punchIgnoredTitle => 'punch_ignored_title'.tr();
  static String get punchIgnoredMessage => 'punch_ignored_message'.tr();
  static String get offlineSavedTitle => 'offline_saved_title'.tr();
  static String get offlineSavedMessage => 'offline_saved_message'.tr();
}
